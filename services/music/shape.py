#!/usr/bin/env python3
# How loud a song is over its length, as 200 numbers from 0 to 100, for the player's picture of it.
#   shape.py <song> <cache folder>
# Reading a song takes a moment, so the numbers are kept by file

import array
import hashlib
import json
import os
import subprocess
import sys

PARTS = 200


def measure(path):
    result = subprocess.run(["ffmpeg", "-v", "quiet", "-nostdin", "-i", "file:" + path, "-vn", "-ac", "1", "-ar", "2000", "-f", "s16le", "-"],
                            stdin=subprocess.DEVNULL, capture_output=True, timeout=120)
    samples = array.array("h")
    samples.frombytes(result.stdout[:len(result.stdout) // 2 * 2])
    if len(samples) < PARTS:
        return []
    size = len(samples) / PARTS
    loud = []
    for part in range(PARTS):
        piece = samples[int(part * size):int((part + 1) * size)]
        loud.append((sum(value * value for value in piece) / len(piece)) ** 0.5)
    # From the quietest to the loudest part. Modern songs are loud all the way and would only be a block otherwise
    ordered = sorted(loud)
    low, high = ordered[PARTS // 20] * 0.6, ordered[-PARTS // 50]
    if high <= low:
        return [0] * PARTS
    return [round(100 * max(0, min(1, (value - low) / (high - low)))) for value in loud]


def main():
    path, folder = sys.argv[1], os.path.join(sys.argv[2], "shapes")
    stamp = os.stat(path).st_mtime_ns
    kept = os.path.join(folder, hashlib.sha1(f"{path}:{stamp}".encode()).hexdigest() + ".json")
    try:
        with open(kept) as file:
            print(file.read())
            return
    except OSError:
        pass
    shape = json.dumps(measure(path))
    os.makedirs(folder, exist_ok=True)
    with open(kept + ".tmp", "w") as file:
        file.write(shape)
    os.replace(kept + ".tmp", kept)
    print(shape)


if __name__ == "__main__":
    main()
