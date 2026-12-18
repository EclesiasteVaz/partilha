/// Formats a byte count for human-readable display.
///
/// Shared between sender queue/selection and receiver progress/history views.
String formatByteSize(
  int? bytes, {
  String unknownLabel = 'Tamanho desconhecido',
}) {
  if (bytes == null) return unknownLabel;
  if (bytes < 1024) return '$bytes B';
  final double kilobytes = bytes / 1024;
  if (kilobytes < 1024) return '${kilobytes.toStringAsFixed(1)} KB';
  final double megabytes = kilobytes / 1024;
  if (megabytes < 1024) return '${megabytes.toStringAsFixed(1)} MB';
  return '${(megabytes / 1024).toStringAsFixed(2)} GB';
}
