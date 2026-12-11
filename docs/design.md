# Design notes

## Start from the physical screen

KOReader sizes interface fonts with `Screen:scaleBySize`, which multiplies by `min(width, height) / 600` and ignores DPI unless the user overrides it. The same "size 24" font therefore ends up very different on different devices:

| Device | Screen | KOReader UI body text |
|---|---|---|
| Kindle (2019) | 600 px wide at 167 dpi | 24 px ≈ 10 pt |
| Kindle Scribe | 1860 px wide at 300 dpi | 75 px ≈ 18 pt |

![Body text at real size: KOReader's default vs Sereno](images/design/physical-size.png)

`sereno/ui/theme.lua` starts from millimetres and points instead:

- **Body size** comes from the screen diagonal: 10 pt below 6.5", 10.5 pt up to 7.5", 11 pt up to 9", 12 pt above.
- **Type scale:** a major third (×1.25).
  - **micro** (−2): running heads and meta.
  - **caption** (−1): status and shelf titles.
  - **body**.
  - **title** (+2).
  - **headline** (+3): the book you're reading.
  - **display** (+5): reserved.
- **Leading:** 1.35 for body text, tightening to 1.05 for display sizes.
- **Spacing:** one baseline unit of 1.5 mm. Every gap is a multiple of it.
- **Margins:** at least 6 mm. On large screens the content column is capped at 110 mm (portrait) or 180 mm (landscape), so lines stay readable and the margins grow instead.
- **Grid:** 6 columns (8 on large or landscape screens) with 4 mm gutters.
- **Touch targets:** at least 7 mm high.
- **Ink:** black text, plus only two greys, `#444` and `#888`. Light-grey text dithers badly on 16-level panels, so there is none.
- **Fonts:** serif (Noto Serif) for book titles, like a cover or a title page, and sans (Noto Sans) for interface text. Both ship with KOReader.

![The type scale](images/design/type-scale.png)

![Margins and columns of four devices, drawn to the same scale](images/design/margins.png)

![Design grid over the home screen](images/design/grid.png)

To get exact pixel sizes through `Font:getFace`, the theme divides by KOReader's scale factor (`Theme:faceSize`).

## One focal point

The home screen answers one question first, "where was I?", then "how is today going?", and then offers a few next books:

| State | Hero | Shelf |
|---|---|---|
| Reading | The current book: page *n of N* in stable print pages, a progress rule, time left at your reading speed, readability | "On your shelf": other books in progress, then new ones |
| Finished | The book you finished: its length and reading time, and "Next: …" | "Up next": the next book in the series, then new books |
| Start | The newest unread book | "Up next" |
| Empty | A short note on how to add books | — |

## The page you read

The reader has the same problem as the interface. KOReader stores the font size and margins in relative pixels (`Screen:scaleBySize`). With the defaults (font 22, margins 10), text is set at 9.5 pt with 1.5 mm side margins on a 6" Kindle, and at 16.6 pt with 2.6 mm margins on a Kindle Scribe. The text runs almost to the bezel.

`sereno/reader/layout.lua` keeps the choices to what a reader changes while reading, like the Kindle's *Aa* panel:

| Choice | Values |
|---|---|
| Font | Any font KOReader has; the panel offers up to four, each written in its own typeface |
| Size | Points, in half steps around a base set by the diagonal (10 / 10.5 / 11.5 / 13.5 pt) |
| Page | Compact, Normal, Roomy. Each pairs margins (5 / 8 / 14 mm, with a line-length cap of 75 / 66 / 58 characters, so on big screens the margins grow instead of the lines) with line spacing (crengine's 100 / 110 / 125 %, which is 1.36 / 1.5 / 1.7 em with Noto Serif) |

Justified text and book-style paragraphs (KOReader's style tweaks for first-line indents, no paragraph gaps, centred headings, no widows and orphans, hyphenation) are on by default and are two switches in Settings.

Values are converted back to KOReader's units for the screen at hand, and applied through KOReader's own events (`SetFontSize`, `SetLineSpace`, `SetPageMargins`) and `ReaderStyleTweak`'s global tweaks. Only the axis that changed is sent, so one tap re-flows the book once. New books get the same through KOReader's `copt_*` defaults and `style_tweaks`, after the user's previous values are kept aside.

![KOReader's default page vs Sereno's Normal page](images/design/reader-margins.png)

The *Aa* panel (`sereno/reader/panel.lua`) is a bottom sheet in four tabs, like the Kindle's, that leaves most of the page in view while it re-flows. *Themes* are named combinations (Compact, Standard, Large, and the reader's own). *Font* shows the family in its own typeface, Bold as five boxes and Size as fourteen numbered boxes, so a level can be seen and reached in one tap. *Layout* holds the page, the alignment and the page style; *More* holds pages or locations, the paragraph style and a way into KOReader's own text settings. Each page choice is drawn as a miniature page with the real proportions of that option; the selected one gets a heavy border, like the Kindle's. In landscape, Size and Page share a row.

![The Aa panel: Themes, Font, Layout and More](images/design/reader-panel-tabs.png)

## Position

A printed page has no fixed size on a screen, so Sereno numbers your position by the text: KOReader's synthetic page map (crengine cuts the text by characters, not by screens) is tuned to the book's print-like page count. *Pages* reads the page from it; *Locations*, like a Kindle, turns the same character position into one location per 128 characters. Neither changes with the font, size or margins.


## The pieces

The home screen is three things under a header, divided by hairlines:

| Piece | On screen |
|---|---|
| **The book** | A small-capitals label (*Continue reading*), the cover with a flat offset shadow, the title in serif, the author, a progress bar, the page and the time left. |
| **Today** | One line: minutes read against the daily goal and the streak, with a short bar on the right. |
| **Shelf** | Real covers on a common baseline with short titles under them, and *See all*. |
| **Tab bar** | KOReader's own outline icons with a word under each: Home, Library, Stats, Search. The active tab is bold with a short rule on top. |

Covers come from CoverBrowser's cache, or Sereno renders the EPUB's own cover image. Without either, it draws a typeset cover. No cards, chips or tiles: on e-ink, hairlines and type do the work.

## Fit the screen, never overflow

`sereno/home/dashboard.lua` gives the book about 40 % of the space between the header and the tab bar, the *Today* line its touch height, and the shelf the rest: four covers on a phone-sized screen, five on a big one. The title takes up to three lines when there is room for everything under it, and lines that don't fit are left out from the bottom (time left first). A long title drops its subtitle ("Frankenstein; or, The Modern Prometheus" → "Frankenstein") rather than being cut mid-phrase. In landscape the book takes the left half and the shelf becomes two by two.

On a device the layout measures text with KOReader's own shaping (`TextBoxWidget`), so the boxes match the glyphs. In previews and tests it uses an estimate. `spec/home_spec.lua` checks every state on several screen sizes, portrait and landscape, for nodes that leave the screen or overlap, that the book and the shelf are present, and that a D-pad can reach every target.

## Refresh as a budget

E-ink refreshes are slow and visible. The home screen paints once with a `flashui` refresh on open, then only the status line changes: one `ui` refresh a minute, driven by the shared, minute-aligned timer in `sereno/eink/refresh.lua`. The timer pauses while the device sleeps or another window covers the home screen. Counting books in the background triggers a single repaint at the end, not one per book.

## Copy

- **Plain words:** *Continue reading*, *About 2 h 13 min left*, *Fairly easy read*. Icons only where a word goes with them, as in the tab bar.
- **Translatable as a whole:** all strings go through `sereno/l10n`, and a spec checks every translation is complete and keeps its placeholders.
