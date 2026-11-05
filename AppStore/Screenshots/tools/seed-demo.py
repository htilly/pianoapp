#!/usr/bin/env python3
"""Ger biblioteket i simulatorn ett naturligt läge inför skärmbilderna: stjärnor på några låtar,
och den importerade låten framlyft. Argument: sökväg till songs.json och låtens namn.
Avsluta appen innan skriptet körs, annars skriver appen över filen."""
import json
import sys

path, title = sys.argv[1], sys.argv[2]
songs = json.load(open(path, encoding="utf-8"))
imported = next(s for s in songs if not s["isExample"])
imported.update(title=title, bestStars=2, bestAccuracy=0.84, timesPlayed=3)
progress = {"example.scale": (3, 0.97), "example.twinkle": (3, 0.93), "example.mary": (2, 0.82)}
for song in songs:
    if song["id"] in progress:
        song["bestStars"], song["bestAccuracy"] = progress[song["id"]]
        song["timesPlayed"] = 4
# Den importerade låten först bland de spelade, så att den lyfts fram.
songs.remove(imported)
songs.insert(0, imported)
json.dump(songs, open(path, "w", encoding="utf-8"), ensure_ascii=False)
print(f"{len(songs)} låtar, framlyft: {title}")
