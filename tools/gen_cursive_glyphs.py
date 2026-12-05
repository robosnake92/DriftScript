#!/usr/bin/env python3
"""Generate data/glyphs_cursive.json: joined lowercase cursive stroke templates.

Each glyph is authored as SVG-style path data (absolute M, L and C commands) on the same
4x6 grid as the print glyphs, y down. Every letter enters from the left at the join height
and leaves to the right at the same height, half way into the gap between slots, so
neighbouring letters meet and the word reads as one joined line. Joins rise through the join
height from the baseline towards the next letter, as joined handwriting does. Curves are flattened to
polylines with points about SPACING grid units apart, then widened by WIDTH inside the glyph
box so the letter bodies fill the slot and the joins stay short. Outside the box the mapping
eases back so the entry and exit points at JOIN_X don't move. The x-height band is then
stretched upwards (XHEIGHT) with ascenders kept below ASCENDER_TOP, so lowercase bodies
span enough height to meet altitude-dependent wind the way the print capitals do.

Usage: gen_cursive_glyphs.py [output path]
"""

import json
import math
import re
import sys
from pathlib import Path

SPACING = 0.15
WIDTH = 1.15
BOX = (0.0, 4.0)
JOIN_X = (-0.75, 4.75)
BASELINE = 4.5
XHEIGHT = (2.5, 1.8)
AUTHORED_TOP = 0.2
ASCENDER_TOP = 0.2

ENTRY = "M -0.75 3.4"
LOOP_EXIT = "C 3.6 4.25 4.25 3.85 4.75 3.4"
BOWL = "C 2.2 2.3 1.0 2.4 0.8 3.4 C 0.6 4.4 1.6 4.8 2.4 4.2 C 2.8 3.8 2.9 3.0 2.9 2.5"
BOWL_ENTRY = f"{ENTRY} C -0.25 3.0 1.8 3.0 2.8 2.7"
ASCENDER_LOOP = "C 0.4 4.2 1.4 2.0 1.6 1.2 C 1.7 0.5 1.2 0.3 1.0 0.8 L 1.0 4.5"


def stem_exit(x: float) -> str:
    return f"C {x} 4.5 {x + 0.4} 4.5 {x + 0.7} 4.4 C 4.1 4.3 4.25 3.85 4.75 3.4"


GLYPHS = {
    "A": [f"{BOWL_ENTRY} {BOWL} L 2.9 4.0 {stem_exit(2.9)}"],
    "B": [f"{ENTRY} C -0.25 3.0 1.4 2.6 1.6 1.2 C 1.7 0.4 1.2 0.2 1.0 0.7 C 0.8 1.4 0.9 3.4 1.0 4.5"
          " C 1.0 3.3 2.0 2.5 2.8 2.8 C 3.6 3.2 3.4 4.5 2.3 4.5 C 1.8 4.5 1.4 4.3 1.2 4.1"
          " C 2.0 4.6 4.25 3.85 4.75 3.4"],
    "C": [f"{ENTRY} C -0.25 3.0 1.8 3.2 2.9 2.8 C 2.7 2.4 2.0 2.3 1.5 2.6 C 0.8 3.0 0.7 4.3 1.6 4.5"
          f" C 2.4 4.65 3.2 4.3 3.7 4.2 C 4.0 4.2 4.25 3.85 4.75 3.4"],
    "D": [f"{BOWL_ENTRY} {BOWL} L 3.0 0.5 L 3.0 4.0 {stem_exit(3.0)}"],
    "E": [f"{ENTRY} C -0.25 3.0 1.5 4.0 2.5 3.4 C 3.2 3.0 3.0 2.4 2.4 2.4 C 1.6 2.4 1.1 3.4 1.2 4.0"
          f" C 1.3 4.6 2.4 4.6 3.0 4.4 {LOOP_EXIT}"],
    "F": [f"{ENTRY} C -0.25 3.0 1.7 2.0 1.9 1.1 C 2.0 0.5 1.5 0.4 1.4 0.9 L 1.6 5.8"
          " C 1.7 6.1 2.2 5.8 2.3 5.2 C 2.4 4.8 2.0 4.5 1.6 4.4 C 2.6 4.3 4.25 3.85 4.75 3.4"],
    "G": [f"{BOWL_ENTRY} {BOWL} L 2.9 5.4 C 2.9 6.1 1.8 6.2 1.6 5.7 C 1.4 5.2 2.4 4.6 3.0 4.4"
          f" {LOOP_EXIT}"],
    "H": [f"{ENTRY} {ASCENDER_LOOP} C 1.2 3.3 1.8 2.5 2.4 2.5 C 3.0 2.5 3.0 3.2 3.0 3.6"
          f" L 3.0 4.1 {stem_exit(3.0)}"],
    "I": [f"{ENTRY} C -0.25 3.0 1.4 3.2 1.8 2.5 L 1.8 4.0 C 1.8 4.5 2.4 4.5 2.9 4.35 {LOOP_EXIT}",
          "M 1.8 1.5 L 1.8 1.8"],
    "J": [f"{ENTRY} C -0.25 3.0 1.6 3.2 2.0 2.5 L 2.0 5.4 C 2.0 6.1 1.0 6.1 1.0 5.6"
          f" C 1.0 5.0 2.2 4.6 3.0 4.4 {LOOP_EXIT}",
          "M 2.0 1.5 L 2.0 1.8"],
    "K": [f"{ENTRY} {ASCENDER_LOOP} C 1.2 3.4 2.0 2.5 2.6 2.6 C 3.2 2.7 2.8 3.5 1.6 3.5"
          " C 2.4 3.6 2.8 4.0 3.0 4.3 C 3.3 4.6 4.25 3.85 4.75 3.4"],
    "L": [f"{ENTRY} C -0.25 3.0 1.8 2.0 2.0 1.2 C 2.1 0.5 1.6 0.3 1.4 0.8 C 1.2 1.6 1.4 3.6 1.5 4.0"
          f" C 1.6 4.5 2.4 4.5 3.0 4.35 {LOOP_EXIT}"],
    "M": [f"{ENTRY} C -0.25 3.0 0.4 3.2 0.5 2.6 C 0.7 2.4 0.9 2.6 0.9 3.0 L 0.9 4.5 L 0.9 3.2"
          " C 1.0 2.6 1.3 2.5 1.6 2.5 C 1.9 2.5 2.0 2.8 2.0 3.1 L 2.0 4.5 L 2.0 3.2"
          f" C 2.1 2.6 2.4 2.5 2.7 2.5 C 3.0 2.5 3.1 2.8 3.1 3.1 L 3.1 4.1 {stem_exit(3.1)}"],
    "N": [f"{ENTRY} C -0.25 3.0 0.7 3.2 0.9 2.6 C 1.1 2.4 1.3 2.6 1.3 3.0 L 1.3 4.5 L 1.3 3.2"
          f" C 1.5 2.6 2.0 2.5 2.4 2.5 C 2.8 2.5 3.0 2.8 3.0 3.2 L 3.0 4.1 {stem_exit(3.0)}"],
    "O": [f"{ENTRY} C -0.25 3.0 0.6 2.1 1.9 2.1 C 2.9 2.1 3.2 3.0 3.0 3.7 C 2.8 4.4 2.2 4.6 1.6 4.5"
          " C 0.9 4.4 0.7 3.6 0.9 3.0 C 1.1 2.4 1.6 2.1 2.2 2.15 C 3.0 2.2 4.0 2.8 4.75 3.4"],
    "P": [f"{ENTRY} C -0.25 3.0 1.0 3.2 1.2 2.5 L 1.2 6.0 L 1.2 3.4 C 1.5 2.6 2.2 2.4 2.7 2.6"
          " C 3.3 2.9 3.2 4.4 2.3 4.5 C 1.9 4.55 1.5 4.4 1.3 4.2 C 2.0 4.5 4.25 3.85 4.75 3.4"],
    "Q": [f"{BOWL_ENTRY} {BOWL} L 2.9 5.8 C 2.9 6.0 3.3 5.6 3.2 5.0 C 3.1 4.6 4.25 3.85 4.75 3.4"],
    "R": [f"{ENTRY} C -0.25 3.0 1.0 2.9 1.3 2.4 C 1.8 2.2 2.5 2.4 2.3 2.9 C 2.1 3.4 2.0 3.9 2.3 4.2"
          " C 2.4 4.5 3.0 4.4 3.5 4.3 C 4.0 4.2 4.25 3.85 4.75 3.4"],
    "S": [f"{ENTRY} C -0.25 3.0 1.0 2.6 1.6 2.3 C 1.9 2.6 2.9 3.3 2.7 4.0 C 2.5 4.6 1.5 4.6 1.2 4.3"
          " C 1.0 4.2 0.9 4.5 1.3 4.6 C 2.0 4.7 3.6 4.4 4.75 3.4"],
    "T": [f"{ENTRY} C -0.25 3.0 1.4 2.0 1.6 1.0 L 1.6 4.0 C 1.6 4.5 2.3 4.5 2.9 4.35 {LOOP_EXIT}",
          "M 0.8 2.4 L 2.6 2.4"],
    "U": [f"{ENTRY} C -0.25 3.0 0.8 3.2 1.0 2.5 L 1.0 3.9 C 1.0 4.5 1.6 4.6 2.0 4.4"
          f" C 2.6 4.1 2.9 3.2 3.0 2.5 L 3.0 4.0 {stem_exit(3.0)}"],
    "V": [f"{ENTRY} C -0.25 3.0 0.8 3.2 1.0 2.6 C 1.4 3.0 1.7 4.5 2.0 4.5 C 2.4 4.5 2.8 3.0 3.0 2.6"
          " C 3.4 2.7 4.1 3.0 4.75 3.4"],
    "W": [f"{ENTRY} C -0.25 3.0 0.5 3.0 0.6 2.6 C 0.7 3.4 0.9 4.5 1.2 4.5 C 1.6 4.5 1.8 3.4 1.9 2.8"
          " C 2.0 3.4 2.2 4.5 2.6 4.5 C 3.0 4.5 3.2 3.2 3.3 2.6 C 3.7 2.7 4.2 3.0 4.75 3.4"],
    "X": [f"{ENTRY} C -0.25 3.0 0.9 2.5 1.6 2.5 C 2.2 2.5 2.2 4.5 2.9 4.5 C 3.5 4.5 4.25 3.85 4.75 3.4",
          "M 2.8 2.5 L 1.2 4.5"],
    "Y": [f"{ENTRY} C -0.25 3.0 0.8 3.2 1.0 2.5 L 1.0 3.9 C 1.0 4.5 1.6 4.6 2.0 4.4"
          " C 2.6 4.1 2.9 3.2 3.0 2.5 L 3.0 5.4 C 3.0 6.1 1.9 6.2 1.7 5.7 C 1.5 5.2 2.6 4.6 3.2 4.4"
          " C 3.8 4.25 4.25 3.85 4.75 3.4"],
    "Z": [f"{ENTRY} C -0.25 3.0 0.8 2.5 1.0 2.5 L 3.0 2.5 L 1.0 4.5 C 1.5 4.3 2.5 4.6 3.0 4.4"
          f" {LOOP_EXIT}"],
}


def cubic(p0, p1, p2, p3, t):
    u = 1.0 - t
    return tuple(u ** 3 * a + 3 * u * u * t * b + 3 * u * t * t * c + t ** 3 * d
                 for a, b, c, d in zip(p0, p1, p2, p3))


def flatten(path: str) -> list[list[float]]:
    tokens = re.findall(r"[MLC]|-?\d+(?:\.\d+)?", path)
    points: list[tuple[float, float]] = []
    i = 0
    while i < len(tokens):
        cmd = tokens[i]
        i += 1
        if cmd == "M":
            points = [(float(tokens[i]), float(tokens[i + 1]))]
            i += 2
        elif cmd == "L":
            end = (float(tokens[i]), float(tokens[i + 1]))
            i += 2
            start = points[-1]
            n = max(1, round(math.dist(start, end) / SPACING))
            points += [(start[0] + (end[0] - start[0]) * k / n, start[1] + (end[1] - start[1]) * k / n)
                       for k in range(1, n + 1)]
        elif cmd == "C":
            ctrl = [(float(tokens[i + 2 * k]), float(tokens[i + 2 * k + 1])) for k in range(3)]
            i += 6
            start = points[-1]
            rough = sum(math.dist(a, b) for a, b in zip([start] + ctrl, ctrl))
            n = max(2, round(rough / SPACING))
            points += [cubic(start, *ctrl, k / n) for k in range(1, n + 1)]
        else:
            raise ValueError(f"unsupported path command {cmd}")
    return [[round(widen(x), 3), round(stretch(y), 3)] for x, y in points]


def stretch(y: float) -> float:
    authored, target = XHEIGHT
    if y >= BASELINE:
        return y
    if y >= authored:
        return BASELINE - (BASELINE - y) * (BASELINE - target) / (BASELINE - authored)
    return ASCENDER_TOP + (y - AUTHORED_TOP) * (target - ASCENDER_TOP) / (authored - AUTHORED_TOP)


def widen(x: float) -> float:
    centre = (BOX[0] + BOX[1]) / 2
    lo, hi = (centre + (edge - centre) * WIDTH for edge in BOX)
    if x < BOX[0]:
        return JOIN_X[0] + (x - JOIN_X[0]) * (lo - JOIN_X[0]) / (BOX[0] - JOIN_X[0])
    if x > BOX[1]:
        return hi + (x - BOX[1]) * (JOIN_X[1] - hi) / (JOIN_X[1] - BOX[1])
    return centre + (x - centre) * WIDTH


def main() -> None:
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "data" / "glyphs_cursive.json"
    table = {ch: [flatten(p) for p in paths] for ch, paths in GLYPHS.items()}
    out.write_text(json.dumps(table, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    main()
