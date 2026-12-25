"""Builds bible.html from the numbered chapters in this folder.

    python build.py

Plain Python 3, nothing to install. The pictures in img/ are embedded, so bible.html works
offline and on its own. Supports the Markdown the chapters use: headings, paragraphs, tables,
lists, pictures, links, bold, italic and code.
Stops with an error when a chapter link or a picture is missing.
"""
import base64
import html
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
STATUS = "Built|Planned|Proposal|Open"
problems = []


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def badge(word):
    return f'<span class="st st-{word.lower()}">{word}</span>'


def link(match, chapters):
    text, url = match.group(1), match.group(2)
    if url.endswith(".md"):
        if url not in chapters:
            problems.append(f"broken link: {url}")
        url = "#" + chapters.get(url, "")
    return f'<a href="{url}">{text}</a>'


def inline(text, chapters):
    codes = []

    def keep(match):
        body = html.escape(match.group(1))
        dot = ""
        if re.fullmatch(r"#[0-9A-Fa-f]{6}", match.group(1)):
            dot = f'<i class="dot" style="background:{match.group(1)}"></i>'
        codes.append(f"{dot}<code>{body}</code>")
        return f"\0{len(codes) - 1}\0"

    text = re.sub(r"`([^`]+)`", keep, text)
    text = html.escape(text, quote=False)
    text = re.sub(r"(\d) (m/s|m|s|HP|MP|EXP|FPS|BPM|min|dB)\b", "\\1\u00a0\\2", text)
    text = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", lambda m: link(m, chapters), text)
    text = re.sub(rf"\*\*({STATUS})\*\*", lambda m: badge(m.group(1)), text)
    text = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"\*(.+?)\*", r"<em>\1</em>", text)
    return re.sub(r"\0(\d+)\0", lambda m: codes[int(m.group(1))], text)


def cells(row):
    return [c.strip() for c in row.strip().strip("|").split("|")]


def table(rows, chapters):
    head, body = cells(rows[0]), [cells(r) for r in rows[2:]]
    for r in body:
        if len(r) != len(head):
            problems.append(f"table row has {len(r)} cells, wants {len(head)}: {r[0]}")

    def cell(text):
        out = inline(text, chapters)
        return re.sub(rf"^({STATUS})\b(?! world)", lambda m: badge(m.group(1)), out)

    out = ['<div class="tw"><table>']
    if any(head):
        out.append("<thead><tr>" + "".join(f"<th>{inline(c, chapters)}</th>" for c in head) + "</tr></thead>")
    out.append("<tbody>")
    for r in body:
        out.append("<tr>" + "".join(f"<td>{cell(c)}</td>" for c in r) + "</tr>")
    out.append("</tbody></table></div>")
    return "".join(out)


def figure(alt, path):
    file = HERE / path
    if not file.exists():
        problems.append(f"missing picture: {path}")
        return ""
    data = base64.b64encode(file.read_bytes()).decode()
    text = html.escape(alt)
    return (f'<figure><img alt="{text}" src="data:image/jpeg;base64,{data}">'
            f"<figcaption>{text}</figcaption></figure>")


def convert(source, chapter_id, chapters):
    lines, out, toc, i = source.splitlines(), [], [], 0
    special = re.compile(r"^(#|\||!\[|- |\d+\. )")
    while i < len(lines):
        line = lines[i]
        if not line.strip():
            i += 1
        elif m := re.match(r"^(#{1,4}) (.+)$", line):
            level, text = len(m.group(1)), m.group(2)
            if level == 1:
                out.append(f"<h1>{inline(text, chapters)}</h1>")
            else:
                anchor = f"{chapter_id}-{slug(text)}"
                out.append(f'<h{level} id="{anchor}">{inline(text, chapters)}</h{level}>')
                if level == 2:
                    toc.append((anchor, re.sub(r"[`*]", "", text)))
            i += 1
        elif line.startswith("|"):
            start = i
            while i < len(lines) and lines[i].startswith("|"):
                i += 1
            out.append(table(lines[start:i], chapters))
        elif m := re.match(r"^!\[(.+)\]\((.+)\)$", line):
            out.append(figure(m.group(1), m.group(2)))
            i += 1
        elif m := re.match(r"^(- |\d+\. )", line):
            tag = "ul" if line.startswith("- ") else "ol"
            pattern = re.compile(r"^- (.+)$" if tag == "ul" else r"^\d+\. (.+)$")
            items = []
            while i < len(lines) and (m := pattern.match(lines[i])):
                items.append(f"<li>{inline(m.group(1), chapters)}</li>")
                i += 1
            out.append(f"<{tag}>{''.join(items)}</{tag}>")
        else:
            start = i
            while i < len(lines) and lines[i].strip() and not (i > start and special.match(lines[i])):
                i += 1
            out.append(f"<p>{inline(' '.join(lines[start:i]), chapters)}</p>")
    return "\n".join(out), toc


def main():
    files = sorted(HERE.glob("[0-9][0-9]-*.md"))
    chapters = {f.name: "ch" + f.name[:2] for f in files}
    nav, body = [], []
    for f in files:
        source = f.read_text(encoding="utf-8")
        cid = chapters[f.name]
        content, toc = convert(source, cid, chapters)
        title = re.sub(r"^\d+\. ", "", source.splitlines()[0].lstrip("# ").strip())
        subs = "".join(f'<li><a href="#{a}">{html.escape(t)}</a></li>' for a, t in toc)
        nav.append(f'<li data-ch="{cid}"><a class="ch" href="#{cid}"><b>{int(f.name[:2])}</b>'
                   f"{html.escape(title)}</a><ul>{subs}</ul></li>")
        body.append(f'<section id="{cid}">{content}</section>')
    if problems:
        sys.exit("Not built:\n  " + "\n  ".join(problems))
    page = (HERE / "template.html").read_text(encoding="utf-8")
    page = page.replace("{{NAV}}", "".join(nav)).replace("{{BODY}}", "\n".join(body))
    (HERE / "bible.html").write_text(page, encoding="utf-8")
    print(f"bible.html: {len(files)} chapters, {len(page) // 1024} KB")


main()
