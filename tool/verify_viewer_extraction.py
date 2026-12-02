"""Checks the validation PDF the way Chrome's built-in viewer reads it.

Chrome's PDF viewer is PDFium. pypdfium2 ships the same engine, so this uses
it for page text (copy) and FPDFText_FindStart (search) on every expected
fragment and on single words taken from them.
"""

import ctypes
import sys

import pypdfium2 as pdfium
import pypdfium2.raw as raw

from verify_validation_extraction import EXPECTED_FRAGMENTS


def find_all(textpage, needle):
    buffer = ctypes.create_string_buffer((needle + "\x00").encode("utf-16-le"))
    handle = raw.FPDFText_FindStart(
        textpage.raw, ctypes.cast(buffer, ctypes.POINTER(ctypes.c_ushort)), 0, 0
    )
    hits = []
    while raw.FPDFText_FindNext(handle):
        start = raw.FPDFText_GetSchResultIndex(handle)
        count = raw.FPDFText_GetSchCount(handle)
        hits.append(textpage.get_text_range(start, count))
    raw.FPDFText_FindClose(handle)
    return hits


def main() -> int:
    if len(sys.argv) != 2:
        raise SystemExit("usage: verify_viewer_extraction.py <pdf>")
    document = pdfium.PdfDocument(sys.argv[1])
    textpage = document[0].get_textpage()
    text = textpage.get_text_range()
    failures = []
    for fragment in EXPECTED_FRAGMENTS:
        if text.count(fragment) != 1:
            failures.append(f"page text has {fragment!r} {text.count(fragment)} times")
        hits = find_all(textpage, fragment)
        if hits != [fragment]:
            failures.append(f"search for {fragment!r} returned {hits!r}")
        for word in fragment.split(" "):
            word_hits = find_all(textpage, word)
            if not word_hits or any(hit != word for hit in word_hits):
                failures.append(f"search for word {word!r} returned {word_hits!r}")
    if failures:
        print("PDFium extraction/search failed:")
        for failure in failures:
            print(f"- {failure}")
        print(f"Extracted text: {text!r}")
        return 1
    print("PDFium copy and search matched every expected Bengali fragment.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
