"""Build docs/report.pdf from the section files in docs/report/.

The sections are joined in file-name order, converted to HTML and printed
to PDF by a headless Chromium browser (Microsoft Edge or Google Chrome).

    pip install markdown
    python scripts/build_report.py            # writes docs/report.pdf
    python scripts/build_report.py --html     # also keeps docs/report/report.html

An image line may end with {: .small } to print it smaller.
"""
import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

import markdown

ROOT = Path(__file__).resolve().parent.parent
SECTIONS = ROOT / "docs" / "report"
OUT_PDF = ROOT / "docs" / "report.pdf"

CSS = """
@page { size: A4; margin: 14mm 14mm 14mm 14mm; }
body { font-family: "Segoe UI", "Helvetica Neue", Arial, sans-serif; font-size: 9.5pt;
       line-height: 1.32; color: #1f2328; }
h1 { font-size: 17pt; margin: 0 0 4pt; }
h2 { font-size: 13pt; margin: 11pt 0 4pt; padding-bottom: 2pt; border-bottom: 1px solid #d0d7de;
     break-after: avoid; }
h3 { font-size: 10.5pt; margin: 8pt 0 3pt; break-after: avoid; }
p, ul, ol { margin: 0 0 5pt; }
li { margin: 0 0 2pt; }
table { border-collapse: collapse; width: 100%; margin: 4pt 0 8pt; font-size: 8.6pt;
        break-inside: auto; }
tr { break-inside: avoid; }
th, td { border: 1px solid #d0d7de; padding: 2pt 4pt; text-align: left; vertical-align: top; }
th { background: #f3f5f7; }
code { font-family: Consolas, "SF Mono", Menlo, monospace; font-size: 8.4pt;
       background: #f3f5f7; padding: 0 2pt; border-radius: 2pt; }
img { display: block; max-width: 100%; max-height: 118mm; margin: 4pt auto 8pt;
      break-inside: avoid; }
img.small { max-height: 62mm; }
.section-break { break-before: page; }
"""


def find_browser():
    names = ["msedge", "microsoft-edge", "google-chrome", "chromium", "chrome"]
    candidates = [
        r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
        r"C:\Program Files\Google\Chrome\Application\chrome.exe",
        "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge",
        "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
    ]
    for c in candidates:
        if os.path.exists(c):
            return c
    for n in names:
        p = shutil.which(n)
        if p:
            return p
    sys.exit("No Edge or Chrome found to print the PDF.")


def main():
    files = sorted(SECTIONS.glob("*.md"))
    if not files:
        sys.exit(f"No section files in {SECTIONS}")
    # utf-8-sig drops the byte-order mark some editors write, which would
    # otherwise hide the first heading of that file.
    parts = [f.read_text(encoding="utf-8-sig") for f in files]
    body = markdown.markdown("\n\n".join(parts), extensions=["tables", "sane_lists", "attr_list"])
    base = SECTIONS.as_uri() + "/"
    html = (f'<!DOCTYPE html><html lang="en"><head><meta charset="utf-8">'
            f'<base href="{base}"><title>SE 2230 Course Management - Final Report</title>'
            f"<style>{CSS}</style></head><body>{body}</body></html>")
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        page = Path(tmp) / "report.html"
        page.write_text(html, encoding="utf-8")
        if "--html" in sys.argv:
            (SECTIONS / "report.html").write_text(html, encoding="utf-8")
        # On Windows the browser process can return before the PDF is
        # written, so wait for the file and print into the temporary folder
        # first, so a failed run leaves no half-written report behind.
        pdf = Path(tmp) / "report.pdf"
        subprocess.run([find_browser(), "--headless", "--disable-gpu", "--no-pdf-header-footer",
                        "--no-first-run", f"--user-data-dir={Path(tmp) / 'profile'}",
                        f"--print-to-pdf={pdf}", page.as_uri()],
                       check=True, capture_output=True, timeout=120)
        for _ in range(120):
            if pdf.exists() and pdf.stat().st_size > 0:
                time.sleep(1)
                break
            time.sleep(0.5)
        else:
            sys.exit("The browser did not write the PDF.")
        shutil.copyfile(pdf, OUT_PDF)
    data = OUT_PDF.read_bytes()
    pages = data.count(b"/Type /Page") - data.count(b"/Type /Pages")
    print(f"{OUT_PDF.relative_to(ROOT)}: {len(files)} sections, {pages} pages")
    if pages > 12:
        print("Warning: the report must be at most 12 pages.")


if __name__ == "__main__":
    main()
