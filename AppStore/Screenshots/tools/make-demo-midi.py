#!/usr/bin/env python3
"""Skriver en MIDI-fil med början av Bachs Preludium i C (BWV 846, fri från upphovsrätt).
Används för att visa en äkta import på skärmbilderna till App Store."""
import base64, struct, sys

BARS = [  # Två toner i vänster hand, tre i höger.
    [60,64,67,72,76],[60,62,69,74,77],[59,62,67,74,77],[60,64,67,72,76],
    [60,64,69,76,81],[60,62,66,69,74],[59,62,67,74,79],[59,60,64,67,72],
    [57,60,64,67,72],[50,57,62,66,72],[55,59,62,67,71],[55,58,64,67,73],
]
TICKS = 120

def vlq(n):
    out = [n & 0x7F]
    while n := n >> 7:
        out.insert(0, (n & 0x7F) | 0x80)
    return bytes(out)

def track(name, events):
    data = b"\x00\xff\x03" + vlq(len(name.encode())) + name.encode()
    now = 0
    for t, msg in sorted(events, key=lambda e: (e[0], e[1][0] != 0x80)):
        data += vlq(t - now) + bytes(msg)
        now = t
    data += b"\x00\xff\x2f\x00"
    return b"MTrk" + struct.pack(">I", len(data)) + data

left, right = [], []
for b, n in enumerate(BARS):
    for half in range(2):
        start = (b * 16 + half * 8) * TICKS
        left += [(start, (0x90, n[0], 70)), (start + 8 * TICKS, (0x80, n[0], 0)),
                 (start + TICKS, (0x90, n[1], 70)), (start + 8 * TICKS, (0x80, n[1], 0))]
        for i, k in enumerate([2, 3, 4, 2, 3, 4]):
            s = start + (i + 2) * TICKS
            right += [(s, (0x90, n[k], 80)), (s + TICKS, (0x80, n[k], 0))]

tempo = b"\x00\xff\x51\x03\x09\x89\x68\x00\xff\x58\x04\x04\x02\x18\x08\x00\xff\x2f\x00"  # 96 bpm, 4/4
midi = b"MThd" + struct.pack(">IHHH", 6, 1, 3, 480 // 4 * 4 // 4)
midi = b"MThd" + struct.pack(">IHHH", 6, 1, 3, TICKS * 4)
midi += b"MTrk" + struct.pack(">I", len(tempo)) + tempo
midi += track("Right hand", right) + track("Left hand", left)
open(sys.argv[1], "wb").write(midi)
print(base64.b64encode(midi).decode())
