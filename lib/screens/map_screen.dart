import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import '../models/detection.dart';
import '../services/auth_service.dart';
import '../services/history_service.dart';
import '../services/inference_service.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import 'about_screen.dart';
import 'capture_screen.dart';
import 'history_screen.dart';
import 'login_screen.dart';

/// Tela "Mapa" — tela principal do app. Mostra a posição do usuário e as
/// detecções salvas, um painel inferior com a última detecção e 3 ações
/// (Histórico, Capturar, Compartilhar), botão de centralizar e de sair.
///
/// Os tiles do OpenStreetMap exigem internet. Isso não afeta a detecção em
/// si (gravação + mel + ONNX continuam 100% offline), só o desenho do mapa.
class MapScreen extends StatefulWidget {
  final InferenceService inferenceService;
  const MapScreen({super.key, required this.inferenceService});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const _fallbackCenter = LatLng(-16.6799, -49.255); // Goiânia, GO

  final _mapController = MapController();
  final _history = HistoryService();
  final _location = LocationService();
  final _auth = AuthService();

  List<Detection> _detections = [];
  LatLng? _userLocation;
  bool _locationDenied = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final history = await _history.loadAll();
    final position = await _location.getCurrentPosition();
    if (!mounted) return;
    setState(() {
      _detections = history;
      _userLocation = position == null
          ? null
          : LatLng(position.latitude, position.longitude);
      _locationDenied = position == null;
      _loading = false;
    });
    if (_userLocation != null) {
      _mapController.move(_userLocation!, 14);
    }
  }

  Future<void> _centerOnUser() async {
    final position = await _location.getCurrentPosition();
    if (position == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Localização indisponível ou permissão negada.')),
      );
      return;
    }
    final latLng = LatLng(position.latitude, position.longitude);
    setState(() {
      _userLocation = latLng;
      _locationDenied = false;
    });
    _mapController.move(latLng, 15);
  }

  Future<void> _openCapture() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CaptureScreen(inferenceService: widget.inferenceService),
      ),
    );
    await _load();
  }

  Future<void> _openHistory() async {
    final selected = await Navigator.push<Detection>(
      context,
      MaterialPageRoute(builder: (_) => const HistoryScreen()),
    );
    await _load();
    if (selected != null && selected.hasLocation) {
      final latLng = LatLng(selected.latitude!, selected.longitude!);
      _mapController.move(latLng, 16);
    }
  }

  void _openAbout() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()));
  }

  // Link para baixar o app (GitHub, Drive etc.). Preencha quando existir.
  static const String _appLink = '';

  void _shareApp() {
    final texto = StringBuffer()
      ..writeln('Anuros do Cerrado')
      ..writeln()
      ..writeln('App que identifica, a partir do som, vocalizações de 5 espécies '
          'de anuros do Cerrado usando deep learning.')
      ..writeln()
      ..write('Projeto de TCC em Ecologia e Análise Ambiental (UFG).');
    if (_appLink.isNotEmpty) {
      texto
        ..writeln()
        ..writeln()
        ..write('Baixe: $_appLink');
    }
    SharePlus.instance.share(ShareParams(text: texto.toString()));
  }

  // ignore: unused_element
  void _shareLast() {
    if (_detections.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhuma detecção salva para compartilhar.')),
      );
      return;
    }
    final d = _detections.first;
    final codes = d.detectedCodes;
    final when = d.timestamp;
    final dateStr = '${when.day.toString().padLeft(2, '0')}/${when.month.toString().padLeft(2, '0')}/${when.year} '
        '${when.hour.toString().padLeft(2, '0')}:${when.minute.toString().padLeft(2, '0')}';
    final text = codes.isEmpty
        ? 'Última detecção ($dateStr): nenhuma espécie detectada.'
        : 'Última detecção ($dateStr): ${codes.join(', ')} '
            '(pico ${(d.topProbability * 100).toStringAsFixed(1)}%)'
            '${d.hasLocation ? ' — ${d.latitude!.toStringAsFixed(5)}, ${d.longitude!.toStringAsFixed(5)}' : ''}';
    SharePlus.instance.share(ShareParams(text: text));
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sair'),
        content: const Text('Encerrar a sessão?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sair')),
        ],
      ),
    );
    if (confirm != true) return;
    await _auth.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => LoginScreen(inferenceService: widget.inferenceService),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[
      for (final d in _detections)
        if (d.hasLocation)
          Marker(
            point: LatLng(d.latitude!, d.longitude!),
            width: 36,
            height: 36,
            child: Icon(
              Icons.location_on,
              color: d.detectedCodes.isEmpty ? AppColors.textSecondary : AppColors.accent,
              size: 36,
            ),
          ),
      if (_userLocation != null)
        Marker(
          point: _userLocation!,
          width: 28,
          height: 28,
          child: const Icon(Icons.my_location, color: Colors.blueAccent, size: 28),
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Anuros do Cerrado'),
        actions: [
          IconButton(icon: const Icon(Icons.info_outline), onPressed: _openAbout),
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _userLocation ?? _fallbackCenter,
                    initialZoom: _userLocation != null ? 14 : 11,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'br.ufg.cerrado.anura_classifier',
                    ),
                    MarkerLayer(markers: markers),
                  ],
                ),
                if (_locationDenied)
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: _InfoBanner(
                      text: 'Localização indisponível — centralize manualmente ou '
                          'conceda permissão para ver sua posição no mapa.',
                    ),
                  ),
                Positioned(
                  right: 16,
                  bottom: 160,
                  child: FloatingActionButton(
                    heroTag: 'center',
                    backgroundColor: AppColors.surface2,
                    foregroundColor: AppColors.textPrimary,
                    onPressed: _centerOnUser,
                    child: const Icon(Icons.my_location),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: _BottomPanel(
                    last: _detections.isEmpty ? null : _detections.first,
                    onHistory: _openHistory,
                    onCapture: _openCapture,
                    onShare: _shareApp,
                  ),
                ),
              ],
            ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final String text;
  const _InfoBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(text, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
    );
  }
}

class _BottomPanel extends StatelessWidget {
  final Detection? last;
  final VoidCallback onHistory;
  final VoidCallback onCapture;
  final VoidCallback onShare;

  const _BottomPanel({
    required this.last,
    required this.onHistory,
    required this.onCapture,
    required this.onShare,
  });

  String _summary() {
    if (last == null) return 'Nenhuma detecção salva ainda.';
    final codes = last!.detectedCodes;
    return codes.isEmpty ? 'Última detecção: nenhuma espécie.' : 'Última detecção: ${codes.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_summary(), style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: _PanelAction(icon: Icons.history, label: 'Histórico', onTap: onHistory),
              ),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: SizedBox(
                    height: 64,
                    child: FilledButton(
                      onPressed: onCapture,
                      style: FilledButton.styleFrom(shape: const CircleBorder()),
                      child: const Icon(Icons.mic, size: 28),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _PanelAction(icon: Icons.share_outlined, label: 'Compartilhar', onTap: onShare),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PanelAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PanelAction({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.textPrimary),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
