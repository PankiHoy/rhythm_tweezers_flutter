/// Typed reads from decoded RIQ JSON. Every failure is a [FormatException],
/// so a malformed archive can never start a half-built level.
library;

/// Largest entity list any format accepts.
const maxChartEntities = 100000;

/// Largest number of sections any format accepts.
const maxChartSections = 4096;

/// Largest number of hairs one section accepts.
const maxSectionHairs = 4096;

double riqNumber(Object? value) {
  final result = value is num
      ? value.toDouble()
      : double.tryParse(value.toString());
  if (result == null || !result.isFinite) {
    throw FormatException('Expected a finite number, got "$value".');
  }
  return result;
}

double riqPositiveNumber(Object? value, String field) {
  final result = riqNumber(value);
  if (result <= 0) {
    throw FormatException('$field must be a positive number.');
  }
  return result;
}

double riqNonNegativeNumber(Object? value, String field) {
  final result = riqNumber(value);
  if (result < 0) {
    throw FormatException('$field must be non-negative.');
  }
  return result;
}

/// The free-form parameter bag an editor entity may carry.
Map<String, dynamic> riqDynamicData(Map<String, dynamic> entry) =>
    entry['dynamicData'] as Map<String, dynamic>? ?? const {};

/// Entities of [root] ordered by beat; [formatName] names the archive kind in
/// the error message.
List<Map<String, dynamic>> riqEntitiesByBeat(
  Map<String, dynamic> root, {
  required String formatName,
}) {
  final rawEntities = root['entities'];
  if (rawEntities is! List<dynamic>) {
    throw FormatException('The $formatName contains no entity list.');
  }
  if (rawEntities.length > maxChartEntities) {
    throw const FormatException('The chart contains too many entities.');
  }
  return rawEntities.cast<Map<String, dynamic>>().toList()..sort(
    (left, right) =>
        riqNumber(left['beat']).compareTo(riqNumber(right['beat'])),
  );
}
