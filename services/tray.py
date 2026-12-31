#!/usr/bin/env python3
"""What Quickshell doesn't say about the apps in the tray: which connection and process each one is, as JSON.
Before that it registers those that are there but don't register themselves again when the shell was restarted.
With `open <service> <path>` it asks one to show itself, and fails if the app can't do that."""
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

WATCHER = ["org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher", "org.kde.StatusNotifierWatcher"]
BUS = ["org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus"]
ITEM = "org.kde.StatusNotifierItem"


def bus(*words):
    """The answer, or None. An app that hangs must not hold up the rest"""
    done = subprocess.run(["busctl", "--user", "--json=short", "--timeout=1", *words], capture_output=True, text=True)
    if done.returncode:
        return None
    try:
        return json.loads(done.stdout)["data"] if done.stdout.strip() else []
    except (ValueError, KeyError):
        return None


def call(target, method, *words):
    answer = bus("call", *target, method, *words)
    return answer[0] if answer else None


def prop(service, path, name):
    return bus("get-property", service, path, ITEM, name)


def registered():
    # ":1.50/StatusNotifierItem", or with a name in front
    items = bus("get-property", *WATCHER, "RegisteredStatusNotifierItems") or []
    return [(service, "/" + path) for service, slash, path in (item.partition("/") for item in items) if slash]


def owner(service):
    return service if service.startswith(":") else call(BUS, "GetNameOwner", "s", service)


def about(item):
    service, path = item
    pid = call(BUS, "GetConnectionUnixProcessID", "s", service) or 0
    try:
        program = os.path.basename(os.readlink(f"/proc/{pid}/exe"))
    except OSError:
        program = ""
    tip = prop(service, path, "ToolTip")
    return {"service": service, "path": path, "pid": pid, "program": program, "id": prop(service, path, "Id") or "",
            "title": prop(service, path, "Title") or "", "tip": tip[2] if tip and len(tip) > 2 else ""}


if sys.argv[1:2] == ["open"]:
    sys.exit(bus("call", sys.argv[2], sys.argv[3], ITEM, "Activate", "ii", "0", "0") is None)

with ThreadPoolExecutor(8) as pool:
    if sys.argv[1:2] == ["adopt"]:
        there = set(pool.map(owner, [service for service, path in registered()]))
        names = [name for name in call(BUS, "ListNames") or [] if name.startswith(":") and name not in there]
        for name, known in zip(names, pool.map(lambda name: prop(name, "/StatusNotifierItem", "Id"), names)):
            if known:
                bus("call", *WATCHER, "RegisterStatusNotifierItem", "s", name)
    print(json.dumps(list(pool.map(about, registered()))))
