# Roadmap

The project is split into small, separately shippable parts. Each part below is a [GitHub issue](https://github.com/whoismjanyway/sereno/issues), grouped into [milestones](https://github.com/whoismjanyway/sereno/milestones), so anyone can pick one up.

## Done

### 0.1: Tiered menus and refresh coordinator
- [x] Tier engine over KOReader's menu order file (`KOMenu:disabled`)
- [x] Adopt and restore the user's own order file
- [x] Customize levels per item, menu search shortcut, gesture actions
- [x] E-ink refresh coordinator (grouping, shared minute timer, flash policy)

### 0.2: Home screen and book metrics (phase 2)
- [x] Book metrics engine: print model, APNX, Adobe, characters per page; words; readability for en/es/de
- [x] Library-wide metrics cache and Open Library download
- [x] Design system from physical units
- [x] Contextual home layout with a vertical budget, plus SVG previews
- [x] KOReader integration:
  - home widget
  - background counting
  - "Pages & readability" dialog
  - folder counting
  - settings
- [x] Spanish translation, translation completeness spec, CI
- [x] Reading layouts in pt/mm, and print page numbers in the reader
- [x] `tools/korender`: drawing with KOReader's real widgets, in CI

### 0.3 to 0.5: The shell, the reader and simplicity
- [x] Shell: Home, Library (with collections), Stats, Search; quick controls; one settings screen; sleep screen
- [x] Reader: Kindle-style bars, the Kindle's Aa panel (Themes, Font, Layout, More), a printed-book page
- [x] Stable pages and Kindle-style locations ([#7](https://github.com/whoismjanyway/sereno/issues/7)); the bottom bar with progress, chapters, contents and search ([#10](https://github.com/whoismjanyway/sereno/issues/10))
- [x] Personal reading speed from KOReader's statistics ([#6](https://github.com/whoismjanyway/sereno/issues/6))
- [x] A collection as a shelf source ([#8](https://github.com/whoismjanyway/sereno/issues/8)); the Home key ([#9](https://github.com/whoismjanyway/sereno/issues/9)); D-pad focus ([#11](https://github.com/whoismjanyway/sereno/issues/11)); landscape home ([#12](https://github.com/whoismjanyway/sereno/issues/12))
- [x] Portuguese, French, German and Italian ([#14](https://github.com/whoismjanyway/sereno/issues/14), [#16](https://github.com/whoismjanyway/sereno/pull/16)); French readability ([#15](https://github.com/whoismjanyway/sereno/issues/15))
- [x] A draft Shell API proposal for KOReader: [shell-api-proposal.md](shell-api-proposal.md) ([#13](https://github.com/whoismjanyway/sereno/issues/13))

## Next

### Validate on devices (needs a reader in hand)
| # | Part | Size |
|---|---|---|
| [#1](https://github.com/whoismjanyway/sereno/issues/1) | Try Sereno on a Kindle (KOReader 2026.x): fonts, covers, taps, refresh | S |
| [#2](https://github.com/whoismjanyway/sereno/issues/2) | Verify `Theme:faceSize` gives the intended pixel sizes on device (photograph a ruler) | S |
| [#3](https://github.com/whoismjanyway/sereno/issues/3) | Time the analyzer on device; yield inside long books if a single count blocks the UI for more than 1 s | M |
| [#4](https://github.com/whoismjanyway/sereno/issues/4) | Night mode: check inverted rendering of covers, rules and greys | S |
| [#5](https://github.com/whoismjanyway/sereno/issues/5) | Calibrate the print model with more reference books whose paperback page count is known | S, ongoing |

### Later
| # | Part | Size |
|---|---|---|
| [#13](https://github.com/whoismjanyway/sereno/issues/13) | Take the [Shell API proposal](shell-api-proposal.md) to KOReader's maintainers, then move Sereno to the hooks they accept | M |

### Good first issues
| Part |
|---|
| More languages: one file each in `sereno/l10n/` (see CONTRIBUTING.md) |
