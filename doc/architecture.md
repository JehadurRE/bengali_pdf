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
4. `BengaliShapedText` wraps only at cluster boundaries, writes an invisible
   logical Unicode run for each line, and paints shaped glyph IDs with their
   x/y advances and offsets over that interaction layer.
5. `BengaliShapedPdfFont` embeds the source font and writes an explicit
   CID-to-GID map. Its visible glyph CIDs deliberately have empty Unicode
   mappings so extraction comes only from the logical layer.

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
3. emits a width-aligned invisible Unicode run that supplies normal text
   selection, copying, extraction, search, and highlight geometry; and
4. paints the shaped glyph IDs with their x/y advances and offsets while
   excluding those visual CIDs from logical extraction.

Android, iOS, Linux, macOS, and Windows use the native FFI backend. Web is a
separate future backend—not a gate for the native 0.1.0 release—because it
requires a maintained WebAssembly implementation of `BengaliTextShaper` with
identical glyph, cluster, advance, offset, and in-memory font semantics.

Each visual glyph remains independently positioned. Before painting it, the
widget emits one invisible Unicode text operation for the source line and
horizontally aligns its text matrix with the shaped line width. That operation
gives viewers continuous geometry for selection and search highlighting. The
visible shaped CIDs map to empty Unicode strings and are marked as PDF
artifacts, so viewers cannot fall back to CID values and mix visual glyph codes
into copied text. Extractors receive the logical line exactly once. The
generated regression PDF is checked with Poppler
in CI, while human review has confirmed conjuncts, vowel signs, reph/ra forms,
wrapping, and mixed content.

## API compatibility

The main library exports only `Bengali*` widget names. `legacy.dart` contains
deprecated wrappers for teams migrating from upstream generic names. It does
not restore the unsafe behavior of an implicit Kalpurush font or automatic ANSI
conversion; an explicit font is always required.
