import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/detection.dart';

/// Histórico local de detecções. Armazenamento simples (lista JSON em
/// shared_preferences) — escolhido por ser o suficiente para o volume de
/// registros de um app de campo e mais rápido de implementar que sqflite
/// dentro do prazo do MVP.
class HistoryService {
  static const _key = 'anura_history_v1';

  /// Lê todos os registros guardados e os devolve do mais recente ao mais
  /// antigo. Sem nada salvo, devolve uma lista vazia.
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

  /// Acrescenta [detection] ao fim da lista guardada, em formato JSON.
  Future<void> save(Detection detection) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    raw.add(jsonEncode(detection.toJson()));
    await prefs.setStringList(_key, raw);
  }

  /// Remove do histórico o registro de [detection]. Ele é identificado pela
  /// data e hora exata da gravação (com microssegundos).
  Future<void> delete(Detection detection) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    final stamp = detection.timestamp.toIso8601String();
    raw.removeWhere(
      (s) => (jsonDecode(s) as Map<String, dynamic>)['timestamp'] == stamp,
    );
    await prefs.setStringList(_key, raw);
  }
}
