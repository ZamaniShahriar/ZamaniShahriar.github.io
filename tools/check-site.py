"""Check the rendered site: every paper is listed, local links work, nothing private leaks.

    python3 tools/check-site.py      (run after `quarto render`)
"""
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
site = root / "_site"
problems = []

dois = re.findall(r'^\s*(?:- )?doi:\s*"([^"]+)"', (root / "data/publications.yml").read_text(), re.M)
if not dois:
    problems.append("no DOIs found in data/publications.yml")
for page in ("publications.html", "cv.html"):
    html = (site / page).read_text()
    problems += [f"{page}: missing {d}" for d in dois if f"https://doi.org/{d}" not in html]

for f in site.glob("*.html"):
    html = f.read_text()
    for link in re.findall(r'(?:href|src)="([^"#?]+)', html):
        if not re.match(r"[a-z]+:|//", link) and not (site / link.lstrip("/")).exists():
            problems.append(f"{f.name}: broken local link {link}")
    text = re.sub(r"<(script|style).*?</\1>", "", html, flags=re.S)
    if re.search(r"\b\d{3}-\d{3}-\d{4}\b(?!-)", re.sub(r"<[^>]+>", " ", text)):
        problems.append(f"{f.name}: looks like it contains a phone number")

print("\n".join(problems) or f"OK: {len(dois)} papers listed, local links work")
sys.exit(bool(problems))
