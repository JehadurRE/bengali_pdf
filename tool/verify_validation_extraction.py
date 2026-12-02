from pathlib import Path
import sys

EXPECTED_FRAGMENTS = (
    "বাংলা PDF — HarfBuzz যাচাইকরণ",
    "যুক্তাক্ষর: ক্ষ জ্ঞ ত্র শ্র র্য ক্র গ্র প্র ব্র স্ত্র।",
    "কারচিহ্ন: কি কী কু কূ কে কৈ কো কৌ।",
    "বাংলাদেশ 2026 — মূল্য ৳৫০০।",
    "রেফ: র্ক কর্ম ধর্ম সূর্য কার্তিক।",
    "যুক্তবর্ণ ভাঙা: ক্\u200cষ র\u200c্য র\u200d্য।",
)


def main() -> int:
    if len(sys.argv) != 2:
        raise SystemExit("usage: verify_validation_extraction.py <text-file>")
    extracted = Path(sys.argv[1]).read_text(encoding="utf-8")
    missing = [fragment for fragment in EXPECTED_FRAGMENTS if fragment not in extracted]
    duplicates = [
        fragment for fragment in EXPECTED_FRAGMENTS if extracted.count(fragment) != 1
    ]
    if missing or duplicates:
        if missing:
            print("Poppler extraction did not preserve expected Bengali text:")
            for fragment in missing:
                print(f"- {fragment!r}")
        if duplicates:
            print("Poppler extraction duplicated expected text:")
            for fragment in duplicates:
                print(f"- {fragment!r} appeared {extracted.count(fragment)} times")
        print(f"Extracted text: {extracted!r}")
        return 1
    print("Poppler extraction preserved each required Bengali fragment exactly once.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
