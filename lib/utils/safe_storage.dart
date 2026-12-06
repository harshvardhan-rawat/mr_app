import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Decodes a JSON list stored in SharedPreferences one record at a time.
///
/// Records that fail to parse are skipped instead of failing the whole load.
/// If anything is skipped (or the stored text is not readable at all), the
/// original text is first copied to a `<key>_backup_<timestamp>` entry, so the
/// next save cannot permanently overwrite the user's data.
///
/// Returns the records that loaded and how many were skipped
/// (-1 means the stored text could not be read at all).
Future<(List<T>, int)> decodeStoredList<T>(
  SharedPreferences prefs,
  String key,
  String raw,
  T Function(Map<String, dynamic> json) fromJson,
) async {
  List<dynamic> rawList;
  try {
    rawList = jsonDecode(raw) as List<dynamic>;
  } catch (e) {
    debugPrint('decodeStoredList($key): unreadable data: $e');
    await _backup(prefs, key, raw);
    return (<T>[], -1);
  }

  final items = <T>[];
  var skipped = 0;
  for (final entry in rawList) {
    try {
      items.add(fromJson(Map<String, dynamic>.from(entry as Map)));
    } catch (e) {
      skipped++;
      debugPrint('decodeStoredList($key): skipped bad record: $e');
    }
  }

  if (skipped > 0) {
    await _backup(prefs, key, raw);
  }
  return (items, skipped);
}

/// Message for the provider's errorMessage, or null when everything loaded.
String? storedListWarning(String label, int skipped) {
  if (skipped == 0) return null;
  if (skipped < 0) {
    return 'Saved $label could not be read. A backup copy was kept.';
  }
  return '$skipped saved $label could not be read and were skipped. '
      'A backup copy was kept.';
}

Future<void> _backup(SharedPreferences prefs, String key, String raw) async {
  try {
    final backupKey = '${key}_backup_${DateTime.now().millisecondsSinceEpoch}';
    await prefs.setString(backupKey, raw);
    debugPrint('decodeStoredList($key): original data backed up to $backupKey');
  } catch (e) {
    debugPrint('decodeStoredList($key): backup failed: $e');
  }
}
