# bengali_pdf example

This Flutter application is the executable native validation example. It uses
the bundled OFL-licensed Noto Sans Bengali font, shapes Bengali with HarfBuzz,
and displays a searchable Type 0 PDF in `PdfPreview`.

The example covers conjuncts, dependent vowel marks, Bengali digits, currency,
cluster-safe wrapped paragraphs, bullet-style layouts, tables, and explicit
mixed-script composition. It reuses one `BengaliPdfTextBuilder` so the font is
embedded only once per document.

```shell
cd example
flutter pub get
flutter run -d windows
```

The repository includes a generated Windows runner so native HarfBuzz code
assets can be validated with `flutter build windows`.

Android, iOS, Linux, macOS, and Windows use the native HarfBuzz backend. Web is
not supported in version 0.1.0 because a matching WebAssembly shaping backend
has not yet been implemented and validated.

The preview toolbar provides platform-supported print, share, and download
operations through `package:printing`.
