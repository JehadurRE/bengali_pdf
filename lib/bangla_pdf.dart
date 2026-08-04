/// Deprecated import shim for applications migrating from `bangla_pdf`.
///
/// Prefer `package:bengali_pdf/bengali_pdf.dart` for new code. This library
/// intentionally exports only the safe compatibility wrappers; it does not
/// restore the upstream package's font-specific ANSI conversion.
@Deprecated('Import package:bengali_pdf/bengali_pdf.dart or legacy.dart.')
library;

export 'legacy.dart';
