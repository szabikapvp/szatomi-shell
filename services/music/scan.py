#!/usr/bin/env python3
# Reads the music folder for the player: every song with its tags, length and cover, and the playlists, which are
# the folders inside its playlists folder. Prints it all as JSON.
#   scan.py <music folder> <cache folder> <extensions, comma separated>
# Tags come from ffprobe and are kept in the cache by file, so only new or changed songs are read again.
# A song's cover is an image next to it with the same name, the one built into the file, or the folder's cover.jpg

import hashlib
import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

# Ones Qt reads without extra plugins come first. Others, like webp, are turned into a jpg in the cache
IMAGE_EXTENSIONS = [".jpg", ".jpeg", ".png", ".bmp", ".webp", ".avif"]
NATIVE_IMAGES = {".jpg", ".jpeg", ".png", ".bmp"}
FOLDER_COVERS = ["cover", "folder", "front", "album"]
PLAYLISTS = "playlists"
CACHE_VERSION = 1


def natural_key(text):
    # Track 2 before track 10
    parts, number = [], ""
    for char in text.lower():
        if char.isdigit():
            number += char
            continue
        if number:
            parts.append((0, int(number), ""))
            number = ""
        parts.append((1, 0, char))
    if number:
        parts.append((0, int(number), ""))
    return parts


def probe(path):
    try:
        result = subprocess.run(
            ["ffprobe", "-v", "quiet", "-print_format", "json", "-show_format", "-show_streams", path],
            capture_output=True, text=True, timeout=30)
        return json.loads(result.stdout or "{}")
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return {}


def read_tags(info):
    # Ogg keeps tags on the audio stream, most others on the container. Keys differ in case between formats
    tags = {}
    for stream in info.get("streams", []):
        if stream.get("codec_type") == "audio":
            tags.update({key.lower(): value for key, value in stream.get("tags", {}).items()})
    tags.update({key.lower(): value for key, value in info.get("format", {}).get("tags", {}).items()})
    return tags


def cached_name(path):
    stat = os.stat(path)
    return hashlib.sha1(f"{path}:{stat.st_mtime_ns}".encode()).hexdigest() + ".jpg"


def to_jpg(args, target):
    try:
        subprocess.run(["ffmpeg", "-v", "quiet", "-y", *args, "-frames:v", "1", "-update", "1",
                        "-vf", "scale='min(800,iw)':-1", "-q:v", "3", target], capture_output=True, timeout=30)
    except (OSError, subprocess.TimeoutExpired):
        return ""
    return target if os.path.exists(target) else ""


# A cover the shell can show: as it is, or turned into a jpg once
def readable(image, covers):
    if not image or os.path.splitext(image)[1].lower() in NATIVE_IMAGES:
        return image
    target = os.path.join(covers, cached_name(image))
    return target if os.path.exists(target) else to_jpg(["-i", image], target)


def extract_cover(path, info, covers):
    pictures = [stream for stream in info.get("streams", []) if stream.get("disposition", {}).get("attached_pic")]
    if not pictures:
        return ""

    target = os.path.join(covers, cached_name(path))
    if os.path.exists(target):
        return target
    return to_jpg(["-i", path, "-map", f"0:{pictures[0]['index']}", "-an"], target)


def read_song(path, covers):
    info = probe(path)
    tags = read_tags(info)
    stem = os.path.splitext(os.path.basename(path))[0]

    # Untagged files are often named "Artist - Title"
    named_artist, _, named_title = stem.replace("_", " ").partition(" - ")
    if not named_title:
        named_artist, named_title = "", named_artist

    try:
        duration = round(float(info.get("format", {}).get("duration", 0)) * 1000)
    except ValueError:
        duration = 0

    return {
        "title": tags.get("title", "").strip() or named_title.strip(),
        "artist": (tags.get("artist") or tags.get("album_artist") or named_artist).strip(),
        "album": tags.get("album", "").strip(),
        "year": tags.get("date", tags.get("year", "")).strip()[:4],
        "track": tags.get("track", "").split("/")[0].strip(),
        "duration": duration,
        "embeddedCover": extract_cover(path, info, covers),
    }


def split_credit(title, artist):
    # Titles from video sites often repeat the artist, like "Artist - Song". The part before the dash
    # is the fuller credit then, with everyone featured
    before, _, after = title.partition(" - ")
    if after and (not artist or artist.lower() in before.lower()):
        return after.strip(), before.strip()
    return title, artist


def image_beside(folder, stem, names):
    # An image named after the song, or with no song named, the folder's own cover. Case-insensitive,
    # since covers come as Cover.JPG as often as cover.jpg
    stems = [stem] if stem else FOLDER_COVERS
    for want in [(stem + ext).lower() for stem in stems for ext in IMAGE_EXTENSIONS]:
        if want in names:
            return os.path.join(folder, names[want])
    return ""


def main():
    root = os.path.realpath(os.path.expanduser(sys.argv[1]))
    cache_dir = sys.argv[2]
    extensions = {"." + ext.strip().lower().lstrip(".") for ext in sys.argv[3].split(",") if ext.strip()}

    covers = os.path.join(cache_dir, "covers")
    os.makedirs(covers, exist_ok=True)
    cache_file = os.path.join(cache_dir, "library.json")

    try:
        with open(cache_file) as file:
            cache = json.load(file)
        if cache.get("version") != CACHE_VERSION:
            cache = {}
    except (OSError, ValueError):
        cache = {}
    known = cache.get("songs", {})

    songs = []
    folder_covers = {}
    for folder, dirs, files in os.walk(root):
        dirs.sort(key=natural_key)
        names = {name.lower(): name for name in files}
        folder_covers[folder] = image_beside(folder, "", names)
        for name in sorted(files, key=natural_key):
            stem, ext = os.path.splitext(name)
            if ext.lower() not in extensions:
                continue
            path = os.path.join(folder, name)
            try:
                stat = os.stat(path)
            except OSError:
                continue
            songs.append({"path": path, "folder": folder, "stamp": [stat.st_mtime_ns, stat.st_size],
                          "sidecar": image_beside(folder, stem, names)})

    # Only songs that are new or changed since the last scan are read, several at once
    stale = [song for song in songs if known.get(song["path"], {}).get("stamp") != song["stamp"]]
    with ThreadPoolExecutor(max_workers=8) as pool:
        for song, data in zip(stale, pool.map(lambda song: read_song(song["path"], covers), stale)):
            known[song["path"]] = {"stamp": song["stamp"], "data": data}

    # Converted several at once too, the first time
    with ThreadPoolExecutor(max_workers=8) as pool:
        images = sorted({song["sidecar"] for song in songs} | set(folder_covers.values()))
        shown = dict(zip(images, pool.map(lambda image: readable(image, covers), images)))
    for song in songs:
        song["sidecar"] = shown[song["sidecar"]]
    folder_covers = {folder: shown[image] for folder, image in folder_covers.items()}

    playlists_root = os.path.join(root, PLAYLISTS)
    tracks = []
    playlists = {}
    for song in songs:
        data = known[song["path"]]["data"]
        title, artist = split_credit(data["title"], data["artist"])
        relative = os.path.relpath(song["path"], playlists_root)
        playlist = relative.split(os.sep)[0] if not relative.startswith("..") and os.sep in relative else ""
        tracks.append({
            "path": song["path"],
            "title": title,
            "artist": artist,
            "album": data["album"],
            "year": data["year"],
            "track": data["track"],
            "duration": data["duration"],
            "cover": song["sidecar"] or data["embeddedCover"] or folder_covers.get(song["folder"], ""),
            "playlist": playlist,
        })
        if playlist and playlist not in playlists:
            playlists[playlist] = folder_covers.get(os.path.join(playlists_root, playlist), "")

    # Empty playlist folders are listed too, so a new one shows up before songs are added
    if os.path.isdir(playlists_root):
        for name in os.listdir(playlists_root):
            if os.path.isdir(os.path.join(playlists_root, name)) and not name.startswith("."):
                playlists.setdefault(name, folder_covers.get(os.path.join(playlists_root, name), ""))

    # Forgets songs that are gone, so the cache doesn't grow forever
    present = {song["path"] for song in songs}
    cache = {"version": CACHE_VERSION, "songs": {path: entry for path, entry in known.items() if path in present}}
    try:
        with open(cache_file + ".tmp", "w") as file:
            json.dump(cache, file)
        os.replace(cache_file + ".tmp", cache_file)
    except OSError:
        pass

    json.dump({
        "tracks": tracks,
        "playlists": [{"id": name, "cover": cover} for name, cover in sorted(playlists.items(), key=lambda item: natural_key(item[0]))],
    }, sys.stdout)


if __name__ == "__main__":
    main()
