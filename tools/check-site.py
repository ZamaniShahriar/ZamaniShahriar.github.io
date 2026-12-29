"""Check the rendered site.    python3 tools/check-site.py      (run after `quarto render`)

Every paper is listed and has its page, the CV PDF is in place, every chart is used, every local link and
#section exists, and no phone number has slipped in.
"""
import html
import re
import sys
from pathlib import Path
from urllib.parse import unquote

root = Path(__file__).resolve().parent.parent
site = root / "_site"
problems = []
pages = {f: f.read_text() for f in site.rglob("*.html") if "site_libs" not in f.parts}


def expect(ok, message):
    if not ok:
        problems.append(message)


# Every source page was rendered
sources = [f for d in ("", "research", "publications", "learn") for f in (root / d).glob("*.qmd")]
for f in sources:
    expect(site / f.relative_to(root).with_suffix(".html") in pages, f"{f.relative_to(root)}: was not rendered")

# Papers
data = (root / "data/publications.yml").read_text()
papers = re.split(r"^  - title:", data.split("\nresearch-areas:")[0], flags=re.M)[1:]
expect(papers, "no papers found in data/publications.yml")
listed = pages.get(site / "publications.html", "")
expect(listed.count('class="pub"') == len(papers), "publications.html: does not list every paper once")
for p in papers:
    title = re.match(r'\s*"(.*)"', p)[1]
    doi = re.search(r'^    doi: "([^"]+)"', p, re.M)[1]
    expect(f"https://doi.org/{doi}" in listed, f"publications.html: missing {doi}")
    slug = re.search(r"^    page: (\S+)", p, re.M)
    if slug:
        source = root / f"publications/{slug[1]}.qmd"
        expect(source.exists(), f"{doi}: there is no publications/{slug[1]}.qmd")
        expect(source.exists() and f'title: "{title}"' in source.read_text(), f"{slug[1]}.qmd: title differs from data/publications.yml")
        expect(f"https://doi.org/{doi}" in pages.get(site / f"publications/{slug[1]}.html", ""), f"{slug[1]}.html: missing its DOI")

# CV
pdf = "cv/shahriar-zamani-cv.pdf"
expect((site / pdf).exists() and (site / pdf).read_bytes()[:5] == b"%PDF-", f"{pdf}: missing or not a PDF")
expect(f'data="{pdf}' in pages.get(site / "cv.html", ""), "cv.html: does not show the PDF")

# Charts
charts = re.findall(r"^  (\w+):$", (root / "data/charts.yml").read_text(), re.M)
for c in charts:
    expect(any(f'data-chart="{c}"' in t for t in pages.values()), f"chart {c} is not used on any page")

# Links, headings and private details, page by page
for f, text in pages.items():
    name = f.relative_to(site)
    markup = re.sub(r"<script\b(?![^>]*\bsrc=).*?</script>", "", text, flags=re.S)
    for link in set(re.findall(r'\s(?:href|src)="([^"]*)"', markup)):
        path, _, section = html.unescape(link).partition("#")
        if re.match(r"[a-z]+:|//", path):
            continue
        path = unquote(path.split("?")[0])
        target = f if not path else (site / path.lstrip("/") if path.startswith("/") else (f.parent / path)).resolve()
        if target.is_dir():
            target = target / "index.html"
        expect(target.exists() and not path.endswith(".qmd"), f"{name}: broken local link {link}")
        if section and target in pages:
            expect(f'id="{unquote(section)}"' in pages[target], f"{name}: no section #{section} in {target.name}")
    expect("{{&lt;" not in markup and "{{<" not in markup, f"{name}: a shortcode was not replaced")
    expect(len(re.findall(r"<h1\b", markup)) == 1, f"{name}: should have exactly one main heading")
    words = re.sub(r"<[^>]+>", " ", re.sub(r"<style.*?</style>", "", markup, flags=re.S))
    expect(not re.search(r"\b\d{3}-\d{3}-\d{4}\b(?!-)", words), f"{name}: looks like it contains a phone number")

print("\n".join(sorted(set(problems))) or f"OK: {len(pages)} pages, {len(papers)} papers, {len(charts)} charts, local links work")
sys.exit(bool(problems))
