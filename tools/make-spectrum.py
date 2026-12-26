"""Rebuild _includes/spectrum.html from data/sbs17.csv.

Only needed if you want to change the home-page figure:
    python3 tools/make-spectrum.py
Bar colours live in styles/dark.scss and styles/light.scss.
"""
import csv
from pathlib import Path

root = Path(__file__).resolve().parent.parent
rows = list(csv.DictReader(open(root / "data/sbs17.csv")))
classes = ["C>A", "C>G", "C>T", "T>A", "T>C", "T>G"]
STEP, BAR, GAP, H = 10, 7, 12, 88          # geometry, in SVG units
top = max(float(r[s]) for r in rows for s in ("SBS17a", "SBS17b"))

out, labels = [], []
for i, r in enumerate(rows):
    k = classes.index(r["context"][2:5])
    x = i * STEP + k * GAP
    if i % 16 == 0:
        labels.append(f'<text x="{x}" y="{2*H+24}">{classes[k].replace(">", "&gt;")}</text>')
    a, b = (max(float(r[s]) / top * H, 1) for s in ("SBS17a", "SBS17b"))
    out.append(f'<rect class="m{k}" x="{x}" y="{H-a:.1f}" width="{BAR}" height="{a:.1f}"/>')
    out.append(f'<rect class="m{k}" x="{x}" y="{H+4}" width="{BAR}" height="{b:.1f}"/>')

width = 96 * STEP + 5 * GAP
svg = (f'<svg class="spectrum" viewBox="0 0 {width} {2*H+30}" role="img" '
       'aria-label="Mutation profiles of signatures SBS17a (above the line) and SBS17b (below), '
       'dominated by T&gt;C and T&gt;G changes respectively">'
       + "".join(out + labels) + "</svg>\n")
(root / "_includes/spectrum.html").write_text(svg)
