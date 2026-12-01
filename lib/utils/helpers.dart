import 'dart:typed_data';
import '../models/detection.dart';
import '../services/inference_service.dart';

// ── Compartilhamento ─────────────────────────────────────────────────────────

/// Link para baixar o app (GitHub, Drive etc.). Preencha quando existir;
/// vazio = a mensagem de compartilhamento sai sem o endereço.
const String kAppLink = 'https://github.com/RodrigoAgt/anuros-cerrado-app/releases/latest/download/app-arm64-v8a-release.apk';

/// Texto de apresentação do app, enviado pelo botão Compartilhar da tela
/// principal. Inclui o link só se [kAppLink] estiver preenchido.
String buildAppShareText() {
  final texto = StringBuffer()
    ..writeln('Anuros do Cerrado')
    ..writeln()
    ..writeln('App que identifica, a partir do som, vocalizações de 5 espécies '
        'de anuros do Cerrado usando deep learning.')
    ..writeln()
    ..write('Projeto de TCC em Ecologia e Análise Ambiental (UFG).');
  if (kAppLink.isNotEmpty) {
    texto
      ..writeln()
      ..writeln()
      ..write('Baixe: $kAppLink');
  }
  return texto.toString();
}

/// Texto de um registro do histórico: data, espécies com percentual e
/// localização (com link do OpenStreetMap quando há coordenada).
String buildDetectionShareText(Detection d) {
  final b = StringBuffer()
    ..writeln('Anuros do Cerrado — registro de campo')
    ..writeln()
    ..writeln('Data: ${formatDateTime(d.timestamp)}');
  final det = detectedWithProb(d);
  if (det.isEmpty) {
    b.writeln('Espécies: nenhuma detectada');
  } else {
    b.writeln('Espécies detectadas (confiança do modelo):');
    for (final e in det) {
      b.writeln('• ${speciesScientificNames[e.key] ?? e.key} (${e.key}): '
          '${formatPercent(e.value)}');
    }
  }
  if (d.hasLocation) {
    final lat = d.latitude!.toStringAsFixed(6);
    final lon = d.longitude!.toStringAsFixed(6);
    b.writeln('Localização: $lat, $lon');
    b.write('https://www.openstreetmap.org/?mlat=$lat&mlon=$lon#map=17/$lat/$lon');
  } else {
    b.write('Localização: indisponível');
  }
  return b.toString();
}

// ── Formatação ───────────────────────────────────────────────────────────────

/// Formata a data e hora como dd/mm/aaaa hh:mm (ex.: 26/11/2026 17:15).
String formatDateTime(DateTime d) {
  return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

/// Formata uma probabilidade de 0 a 1 como porcentagem com uma casa e
/// vírgula decimal (ex.: 0.986 vira "98,6%").
String formatPercent(double p) {
  return '${(p * 100).toStringAsFixed(1).replaceAll('.', ',')}%';
}

// ── Detecções ────────────────────────────────────────────────────────────────

/// Espécies detectadas em [d] (acima do limiar do modelo) com a probabilidade
/// de cada uma, da maior para a menor. Lista vazia = nenhuma espécie.
List<MapEntry<String, double>> detectedWithProb(Detection d) {
  final out = <MapEntry<String, double>>[
    for (int i = 0; i < d.species.length; i++)
      if (d.detected[i]) MapEntry(d.species[i], d.probabilities[i]),
  ];
  out.sort((a, b) => b.value.compareTo(a.value));
  return out;
}

// ── Áudio ────────────────────────────────────────────────────────────────────

/// Devolve só as amostras PCM de um WAV, percorrendo os chunks até achar
/// "data" (descarta o cabeçalho). Lança exceção se o chunk não existir.
Uint8List stripWavHeader(Uint8List bytes) {
  int i = 12;
  while (i < bytes.length - 8) {
    final tag = String.fromCharCodes(bytes.sublist(i, i + 4));
    final size = bytes[i + 4] |
        (bytes[i + 5] << 8) |
        (bytes[i + 6] << 16) |
        (bytes[i + 7] << 24);
    i += 8;
    if (tag == 'data') return bytes.sublist(i, i + size);
    i += size;
  }
  throw Exception('Chunk "data" não encontrado no WAV.');
}

// ── Resultado ────────────────────────────────────────────────────────────────

/// Texto do resultado de uma captura ainda não salva: data e, para cada
/// espécie detectada, código, nome científico e percentual. Sem detecção,
/// informa que nenhuma espécie foi detectada.
String buildResultShareText(InferenceResult r, DateTime when) {
  final lines = <String>['Detecção Anuros do Cerrado — ${formatDateTime(when)}'];
  var found = false;
  for (int i = 0; i < r.species.length; i++) {
    if (!r.detected[i]) continue;
    found = true;
    final name = speciesScientificNames[r.species[i]] ?? r.species[i];
    lines.add('${r.species[i]} ($name): ${formatPercent(r.probabilities[i])}');
  }
  if (!found) lines.add('Nenhuma espécie detectada.');
  return lines.join('\n');
}
