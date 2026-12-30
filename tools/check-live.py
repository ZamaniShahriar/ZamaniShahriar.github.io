"""Check the published website.    python3 tools/check-live.py

Every page, the CV, the photo and the icons open, the address is secure, and a wrong address shows
the "Page not found" page. To check a copy somewhere else, add its address at the end of the command.
"""
import re
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.request import urlopen

root = Path(__file__).resolve().parent.parent
config = (root / "_quarto.yml").read_text()
url = (sys.argv[1] if len(sys.argv) > 1 else re.search(r"site-url: (\S+)", config)[1]).rstrip("/")
name = re.search(r'^  title: "(.*)"', config, re.M)[1]


def get(address):
    """Status, final address and content"""
    try:
        with urlopen(address, timeout=20) as r:
            return r.status, r.url, r.read()
    except HTTPError as e:
        return e.code, address, e.read()
    except (URLError, OSError) as e:
        return 0, address, str(getattr(e, "reason", e)).encode()


def page(path):
    status, _, body = get(f"{url}/{path}")
    if status != 200:
        return f"{path}: does not open ({status or body.decode()})"
    if b"<h1" not in body or name.encode() not in body:
        return f"{path}: opens, but does not look like a page of this website"


def file(path, start):
    status, _, body = get(f"{url}/{path}")
    if status != 200:
        return f"{path}: does not open ({status or body.decode()})"
    if not body.lstrip().startswith(start):
        return f"{path}: opens, but is not the right kind of file"


def missing_page():
    status, _, body = get(f"{url}/this-page-does-not-exist")
    if status != 404 or b"Page not found" not in body:
        return f'a wrong address does not show the "Page not found" page ({status})'


def secure():
    if url.startswith("https://") and not get(url.replace("https://", "http://", 1))[1].startswith("https://"):
        return "http:// does not switch to the secure https:// address. On GitHub, tick Settings > Pages > Enforce HTTPS."


sources = [f.relative_to(root).with_suffix(".html").as_posix()
           for d in ("", "research", "publications", "learn") for f in (root / d).glob("*.qmd") if f.name != "404.qmd"]
checks = [lambda p=p: page(p) for p in sources] + [
    lambda: page(""), missing_page, secure,
    lambda: file("cv/shahriar-zamani-cv.pdf", b"%PDF-"),
    lambda: file("images/shahriar-zamani.jpg", b"\xff\xd8"),
    lambda: file("images/favicon.svg", b"<svg"),
    lambda: file("images/favicon.png", b"\x89PNG"),
    lambda: file("sitemap.xml", b"<?xml"),
]

# A new version can take a moment to reach every page, so try failed checks again before reporting them
for wait in (0, 10, 20):
    time.sleep(wait)
    with ThreadPoolExecutor(8) as pool:
        results = list(pool.map(lambda c: (c, c()), checks))
    problems = [message for _, message in results if message]
    if len(problems) > len(sources):
        problems = [f"{url} is not online"]
    checks = [c for c, message in results if message]
    if not problems:
        break

print("\n".join("PROBLEM " + p for p in problems) or f"OK: {url} is online, and all {len(sources)} pages, the CV and the pictures open")
sys.exit(bool(problems))
