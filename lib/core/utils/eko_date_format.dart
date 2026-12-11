DateTime? parseEkoDate(Object? value) {
  if (value is DateTime) return value;
  final raw = value?.toString().trim() ?? '';
  if (raw.isEmpty) return null;

  final localized = RegExp(
    r'^(\d{2})/(\d{2})/(\d{4})(?:\s+(\d{2}):(\d{2}))?$',
  ).firstMatch(raw);
  if (localized != null) {
    return DateTime(
      int.parse(localized.group(3)!),
      int.parse(localized.group(2)!),
      int.parse(localized.group(1)!),
      int.tryParse(localized.group(4) ?? '') ?? 0,
      int.tryParse(localized.group(5) ?? '') ?? 0,
    );
  }

  return DateTime.tryParse(raw);
}

String formatEkoDate(Object? value, {String fallback = '—'}) {
  final parsed = parseEkoDate(value);
  if (parsed == null) return fallback;
  final local = parsed.isUtc ? parsed.toLocal() : parsed;
  return '${_twoDigits(local.day)}/${_twoDigits(local.month)}/${local.year}';
}

String formatEkoDateTime(Object? value, {String fallback = '—'}) {
  final raw = value?.toString().trim() ?? '';
  final parsed = parseEkoDate(value);
  if (parsed == null) return fallback;
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw)) {
    return formatEkoDate(parsed, fallback: fallback);
  }

  final local = parsed.isUtc ? parsed.toLocal() : parsed;
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final period = local.hour < 12 ? 'a. m.' : 'p. m.';
  return '${formatEkoDate(local)} · ${_twoDigits(hour)}:${_twoDigits(local.minute)} $period';
}

String formatEkoTime(Object? value, {String fallback = '—'}) {
  final raw = value?.toString().trim() ?? '';
  final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(raw);
  if (match == null) return fallback;
  final hour24 = int.tryParse(match.group(1) ?? '');
  final minute = int.tryParse(match.group(2) ?? '');
  if (hour24 == null || minute == null || hour24 > 23 || minute > 59) {
    return fallback;
  }
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final period = hour24 < 12 ? 'a. m.' : 'p. m.';
  return '${_twoDigits(hour12)}:${_twoDigits(minute)} $period';
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');

String formatEkoRelativeTime(DateTime value, {DateTime? now}) {
  final difference = (now ?? DateTime.now()).difference(value);
  if (difference.isNegative) return 'Próximamente';
  if (difference.inMinutes < 1) return 'Ahora';
  if (difference.inMinutes < 60) return 'Hace ${difference.inMinutes} min';
  if (difference.inHours < 24) return 'Hace ${difference.inHours} h';
  if (difference.inDays < 7) return 'Hace ${difference.inDays} días';
  return formatEkoDate(value);
}
