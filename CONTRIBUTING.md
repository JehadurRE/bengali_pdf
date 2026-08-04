# Contributing

Contributions are welcome when they improve correctness, portability,
documentation, or verified font compatibility.

1. Open an issue before changing public API or adding a font.
2. For a font contribution, include its authoritative source, exact license,
   copyright notice, checksum, available faces, and a Bengali rendering corpus.
3. Do not apply one legacy encoding map to unrelated fonts.
4. Add tests for every bug and public behavior.
5. Run:

```shell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter pub publish --dry-run
```

By contributing code, you agree that your contribution is distributed under
the project's BSD-3-Clause license. Font assets retain their own licenses.
