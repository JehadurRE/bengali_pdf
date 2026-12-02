# Architecture and compatibility

## Boundary

`bengali_pdf` is a font-loading, script-segmentation, and PDF-widget layer over
`package:pdf`. It does not silently rewrite Unicode text into a legacy font
encoding.

## Rendering pipeline

1. The application loads an explicit `BengaliFont` through a provider and
   `BengaliFontRegistry`.
2. `HarfBuzzBengaliTextShaper` creates an OpenType-shaped run from the exact
   font bytes and face index that will be embedded.
3. `BengaliPdfTextBuilder` reuses one shaped font across document widgets.
4. `BengaliShapedText` wraps only at cluster boundaries and writes each
   shaped cluster as one selectable unit: an invisible anchor glyph carrying
   the cluster's Unicode, followed by the visible glyph IDs at their exact
   HarfBuzz x/y advances and offsets.
5. `BengaliShapedPdfFont` embeds the source font and writes an explicit
   CID-to-GID map. Anchor CIDs map to the unit's source text and are as wide
   as its shaped advance; visible CIDs have zero width and map to U+200B.

The older segmentation widgets remain migration helpers but use
`package:pdf`'s nominal-glyph path and are not the production Bengali renderer.

## Font categories

### Unicode fonts

Noto Sans Bengali and modern Unicode fonts are passed source Unicode unchanged.
This protects searchable/copyable text and prevents a font-specific ANSI map
from corrupting unrelated fonts.

### Legacy ANSI fonts

Legacy Bengali fonts can assign glyphs to Latin/extended-Latin code points and
therefore require a mapping designed for one precise font/version. Those maps
are compatibility backends, not universal Bengali shaping. This release does
not bundle a legacy font because the upstream Kalpurush binary did not include
clear redistributable font-license provenance.

## OpenType shaping

Manual review confirmed that the standard `package:pdf` 3.13.0 text pipeline
does not execute GSUB/GPOS. The native release-candidate path therefore bypasses
its character-driven TTF subsetter and uses HarfBuzz plus a package-local Type 0
font adapter.

The implemented path:

1. shapes a directionally uniform run with the exact embedded font;
2. lays out and wraps using shaped cluster advances;
3. emits one width-aligned invisible Unicode anchor per cluster that supplies
   text selection, copying, extraction, search, and highlight geometry; and
4. paints the shaped glyph IDs with their x/y advances and offsets while
   excluding those visual CIDs from logical extraction.

Android, iOS, Linux, macOS, and Windows use the native FFI backend. Web is a
separate future backend—not a gate for the native 0.1.0 release—because it
requires a maintained WebAssembly implementation of `BengaliTextShaper` with
identical glyph, cluster, advance, offset, and in-memory font semantics.

Each visual glyph remains independently positioned. Every cluster is wrapped
in an `/ActualText` span and starts with an invisible (text rendering mode 3)
anchor at the cluster origin. The anchor's ToUnicode entry is the cluster's
logical source text and its PDF width is the cluster's shaped advance, so
the anchors tile each line with no gaps or overlaps. A cluster with no
advance of its own (a stand-alone ZWNJ/ZWJ, or a conjunct part that HarfBuzz
reports separately and draws back over the previous cluster) joins the
previous unit.

The visible glyphs follow the anchor. Each one is a separate text object
that starts exactly at the unit origin with a zero-width blank and reaches
its HarfBuzz x offset through a TJ adjustment (y offsets use text rise).
Their CIDs have zero width and map to U+200B rather than to an empty string:
pdf.js treats an empty ToUnicode entry as missing and falls back to the raw
CID, which leaks control characters into copied text and breaks search.

These details come from how the three common viewer engines read text:

- **Poppler** honours `/ActualText` and measures a span from its first to its
  last glyph, so each unit ends with a zero-width blank at its advance.
- **PDFium (Chrome)** also honours `/ActualText`, but sorts text objects by
  start position and attaches the text to the first one; every object of a
  unit therefore starts at the anchor's position. It ignores text objects
  with an empty bounding box, so anchors always use an outlined glyph, and it
  infers word spaces from glyph widths, so a space is written as its own
  anchor rather than left to a gap.
- **pdf.js (Firefox)** ignores `/ActualText` and drops `\p{Cf}` characters,
  so it reads each anchor's Unicode and skips the U+200B visible glyphs.

CI regenerates the validation PDF and checks the extracted text with Poppler
(`pdftotext`), PDFium (`pypdfium2`, page text and search), and pdf.js
(`getTextContent`). Human review has confirmed conjuncts, vowel signs,
reph/ra forms, wrapping, and mixed content.

## API compatibility

The main library exports only `Bengali*` widget names. `legacy.dart` contains
deprecated wrappers for teams migrating from upstream generic names. It does
not restore the unsafe behavior of an implicit Kalpurush font or automatic ANSI
conversion; an explicit font is always required.
