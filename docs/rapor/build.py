"""Builds docs/rapor/rapor.pdf from rapor.md.

`{{tablo prd.md#5.1}}` copies the table under that heading, so requirements, tasks and
risks have a single source. `@@NAME@@` is filled from a JSON file that stays out of the
repository: `python docs/rapor/build.py teslim/kapak.json teslim/proje-raporu.pdf`.
Needs `pip install markdown` and Edge or Chrome.
"""
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import markdown

HERE = Path(__file__).parent
DOCS = HERE.parent
BROWSERS = [
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
]


def table(match: re.Match) -> str:
    name, heading = match[1], match[2]
    text = (DOCS / name).read_text(encoding="utf-8")
    start = re.search(rf"^#+ {re.escape(heading)}[^\n]*\n", text, re.M)
    if not start:
        sys.exit(f"heading not found: {name}#{heading}")
    lines = text[start.end():].split("\n")
    first = next(i for i, line in enumerate(lines) if line.startswith("|"))
    rows = []
    for line in lines[first:]:
        if not line.startswith("|"):
            break
        # Links in the docs are relative to other files and mean nothing in a PDF.
        rows.append(re.sub(r"\[([^\]]+)\]\((?!http)[^)]*\)", r"\1", line))
    return "\n".join(rows)


def main() -> None:
    source = (HERE / "rapor.md").read_text(encoding="utf-8")
    source = re.sub(r"\{\{tablo (\S+?)#([^}]+)\}\}", table, source)
    values = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8")) if len(sys.argv) > 1 else {}
    source = re.sub(r"@@(\w+)@@", lambda m: values.get(m[1], "(doldurulacak)"), source)
    source = source.replace("\n{: .serbest }", "\n\n<!--serbest-->")
    body = markdown.markdown(source, extensions=["tables", "attr_list", "md_in_html", "toc"])
    # `{: .serbest }` below a table lets its first column wrap. python-markdown can't give a
    # table a class, so a comment stands in for it until the HTML exists.
    parts = body.split("<!--serbest-->")
    for i in range(len(parts) - 1):
        at = parts[i].rindex("<table>")
        parts[i] = parts[i][:at] + '<table class="serbest">' + parts[i][at + 7:]
    body = "".join(parts)
    css = (HERE / "rapor.css").read_text(encoding="utf-8")
    html = HERE / ".rapor.html"  # Next to the source, so relative image paths work.
    html.write_text(
        f'<!doctype html><html lang="tr"><meta charset="utf-8"><title>Abdy Remote Desktop: '
        f"Proje Raporu</title><style>{css}</style><body>{body}</body></html>",
        encoding="utf-8",
    )
    browser = next((b for b in BROWSERS if Path(b).exists()), None)
    if browser is None:
        sys.exit("Edge or Chrome is needed to print the PDF")
    output = (Path(sys.argv[2]) if len(sys.argv) > 2 else HERE / "rapor.pdf").resolve()
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as profile:
        subprocess.run(
            [browser, "--headless=new", "--disable-gpu", f"--user-data-dir={profile}",
             "--no-pdf-header-footer", "--virtual-time-budget=10000",
             f"--print-to-pdf={output}", html.as_uri()],
            check=True, capture_output=True, timeout=120,
        )
    html.unlink()
    print(output, output.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
