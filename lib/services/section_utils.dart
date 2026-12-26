/// Helpers for parsing the `@@CL:SECTION@@` framed shell output.
library;

/// Splits output such as `@@CL:PROPS@@...@@CL:CORES@@...` into its sections.
Map<String, String> splitMarkedSections(String raw) {
  final pattern = RegExp(r'@@CL:([A-Z_]+)@@');
  final matches = pattern.allMatches(raw).toList(growable: false);
  final sections = <String, String>{};
  for (var i = 0; i < matches.length; i++) {
    final match = matches[i];
    final name = match.group(1);
    if (name == null) continue;
    final start = match.end;
    final end = i + 1 < matches.length ? matches[i + 1].start : raw.length;
    sections[name] = raw.substring(start, end);
  }
  return sections;
}

/// Parses lines of `key=value` pairs. The first `=` separates key and value.
Map<String, String> parseKeyValueLines(String content) {
  final result = <String, String>{};
  for (final rawLine in content.split('\n')) {
    final line = rawLine.replaceAll('\r', '');
    final index = line.indexOf('=');
    if (index <= 0) continue;
    final key = line.substring(0, index).trim();
    if (key.isEmpty) continue;
    result[key] = line.substring(index + 1).trim();
  }
  return result;
}

String firstNonEmpty(Iterable<String?> values, {String fallback = ''}) {
  for (final value in values) {
    final clean = value?.trim() ?? '';
    if (clean.isNotEmpty) return clean;
  }
  return fallback;
}

String cleanLine(String? value) => value?.replaceAll('\r', '').trim() ?? '';
