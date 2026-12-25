# The Mitria bible

**Read:** open `bible.html` in a browser (it works offline), or read the chapters here, starting with
[chapter 0](00-start-here.md).

**Update:** edit the Markdown, then rebuild the page with `python build.py` (plain Python 3, nothing to install).

| File | What it is |
| --- | --- |
| `00-*.md` to `10-*.md` | The chapters. **The only place to edit content** |
| `bible.html` | Generated. Never edit it by hand |
| `build.py`, `template.html` | Build the page, and how it looks |
| `img/` | Pictures (JPEG), embedded into the page |

## Updating a chapter

1. Change the value in its home chapter and remove the old one. The bible shows only what holds now; Git keeps the rest.
2. Set the right label: Built, Planned, Proposal or Open. Chapter 0 explains them.
3. Only the user turns a Proposal into Planned. When that happens, add a line to [chapter 10](10-decisions-and-questions.md).
4. Run `python build.py`, and keep the Markdown and `bible.html` in the same change.

The builder knows headings, paragraphs, tables, flat lists, pictures on their own line, links, bold, italic and code. A
colour such as `#5EE89C` in code marks gets a swatch. A missing picture, a broken chapter link or an uneven table row
stops the build with a message.
