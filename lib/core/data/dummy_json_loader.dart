import 'dart:convert';
import 'package:flutter/services.dart';

/// Reads the same JSON envelope expected from the future backend.
abstract final class DummyJsonLoader {
  static Future<Map<String, dynamic>> object(String file) async {
    final value = jsonDecode(await rootBundle.loadString('data_dummy/$file'));
    if (value is! Map<String, dynamic>) {
      throw FormatException('Invalid dummy response: $file');
    }
    return value;
  }

  static Future<List<Map<String, dynamic>>> rows(String file) async {
    final value = (await object(file))['data'];
    if (value is! List) throw FormatException('Invalid data array: $file');
    return value.map((row) => Map<String, dynamic>.from(row as Map)).toList();
  }
}
