import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/detection.dart';

/// Histórico local de detecções. Armazenamento simples (lista JSON em
/// shared_preferences) — escolhido por ser o suficiente para o volume de
/// registros de um app de campo e mais rápido de implementar que sqflite
/// dentro do prazo do MVP.
class HistoryService {
  static const _key = 'anura_history_v1';

  Future<List<Detection>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    final items = raw
        .map((s) => Detection.fromJson(jsonDecode(s) as Map<String, dynamic>))
        .toList();
    // Mais recente primeiro.
    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items;
  }

  Future<void> save(Detection detection) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    raw.add(jsonEncode(detection.toJson()));
    await prefs.setStringList(_key, raw);
  }
}
