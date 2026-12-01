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
import '../utils/helpers.dart';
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

  /// Cria o estado da tela.
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  // ── Constantes, serviços e estado ──────────────────────────────────────────
  static const _fallbackCenter = LatLng(-16.6799, -49.255); // Goiânia, GO

  final _mapController = MapController();
  final _history = HistoryService();
  final _location = LocationService();
  final _auth = AuthService();

  List<Detection> _detections = [];
  LatLng? _userLocation;
  bool _locationDenied = false;
  bool _loading = true;

  // ── Ciclo de vida ──────────────────────────────────────────────────────────

  /// Ao abrir a tela, carrega o histórico e a posição do usuário.
  @override
  void initState() {
    super.initState();
    _load();
  }

  // ── Dados e localização ────────────────────────────────────────────────────

  /// Lê o histórico salvo e a posição atual. Havendo localização, centraliza
  /// o mapa no usuário (zoom 14); sem ela, a tela mostra um aviso.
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

  /// Recentraliza o mapa na posição atual (zoom 15). Sem permissão ou GPS,
  /// mostra um aviso e não altera o mapa.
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

  // ── Navegação ──────────────────────────────────────────────────────────────

  /// Abre a tela de captura e, ao voltar, recarrega o histórico no mapa.
  Future<void> _openCapture() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CaptureScreen(inferenceService: widget.inferenceService),
      ),
    );
    await _load();
  }

  /// Abre o histórico. Se o usuário escolher "Ver no mapa" em um registro,
  /// centraliza o mapa nele (zoom 16).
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

  /// Abre a tela "Sobre".
  void _openAbout() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()));
  }

  // ── Ações ──────────────────────────────────────────────────────────────────

  /// Compartilha o texto de apresentação do app (nome, descrição e link).
  void _shareApp() {
    SharePlus.instance.share(ShareParams(text: buildAppShareText()));
  }

  /// Pergunta "Encerrar a sessão?" e devolve true se o usuário confirmar.
  Future<bool> _confirmLogout() async {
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
    return confirm == true;
  }

  /// Após confirmação, encerra a sessão e volta ao login, limpando a
  /// pilha de telas.
  Future<void> _logout() async {
    if (!await _confirmLogout()) return;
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

  // ── Interface ──────────────────────────────────────────────────────────────

  /// Marcadores do mapa: um por detecção com coordenada (destaque se houve
  /// espécie, cinza se não) e um para a posição do usuário.
  List<Marker> _buildMarkers() {
    return [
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
  }

  /// Barra superior com o título e os botões "Sobre" e "Sair".
  AppBar _buildAppBar() {
    return AppBar(
      title: const Text('Anuros do Cerrado'),
      actions: [
        IconButton(icon: const Icon(Icons.info_outline), onPressed: _openAbout),
        IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
      ],
    );
  }

  /// Mapa do OpenStreetMap com os marcadores, centrado no usuário (ou em
  /// Goiânia, se não houver localização).
  Widget _buildMap() {
    return FlutterMap(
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
        MarkerLayer(markers: _buildMarkers()),
      ],
    );
  }

  /// Aviso no topo do mapa quando a localização está indisponível.
  Widget _buildLocationBanner() {
    return const Positioned(
      top: 12,
      left: 12,
      right: 12,
      child: _InfoBanner(
        text: 'Localização indisponível — centralize manualmente ou '
            'conceda permissão para ver sua posição no mapa.',
      ),
    );
  }

  /// Botão flutuante que recentraliza o mapa na posição do usuário.
  Widget _buildCenterButton() {
    return Positioned(
      right: 16,
      bottom: 160,
      child: FloatingActionButton(
        heroTag: 'center',
        backgroundColor: AppColors.surface2,
        foregroundColor: AppColors.textPrimary,
        onPressed: _centerOnUser,
        child: const Icon(Icons.my_location),
      ),
    );
  }

  /// Painel inferior com a última detecção e os botões de ação.
  Widget _buildBottomPanel() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: _BottomPanel(
        last: _detections.isEmpty ? null : _detections.first,
        onHistory: _openHistory,
        onCapture: _openCapture,
        onShare: _shareApp,
      ),
    );
  }

  /// Monta a tela: mapa ao fundo e, por cima, aviso, botão de centralizar
  /// e painel inferior. Durante o carregamento mostra só um indicador.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                _buildMap(),
                if (_locationDenied) _buildLocationBanner(),
                _buildCenterButton(),
                _buildBottomPanel(),
              ],
            ),
    );
  }
}

/// Faixa de aviso (texto pequeno sobre fundo de superfície) usada no mapa.
class _InfoBanner extends StatelessWidget {
  final String text;
  const _InfoBanner({required this.text});

  /// Desenha o texto dentro de um contêiner com borda arredondada.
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

/// Painel inferior da tela principal: resumo da última detecção e as três
/// ações (Histórico, Capturar, Compartilhar).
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

  /// Frase de resumo: sem registros, nenhuma espécie, ou as espécies
  /// detectadas na última captura.
  String _summary() {
    if (last == null) return 'Nenhuma detecção salva ainda.';
    final codes = last!.detectedCodes;
    return codes.isEmpty ? 'Última detecção: nenhuma espécie.' : 'Última detecção: ${codes.join(', ')}';
  }

  /// Botão redondo do microfone que inicia uma nova captura.
  Widget _buildCaptureButton() {
    return Expanded(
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
    );
  }

  /// Monta o painel: resumo no topo e, abaixo, Histórico, microfone e
  /// Compartilhar lado a lado.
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
              _buildCaptureButton(),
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

/// Ação do painel: ícone com rótulo embaixo, tocável.
class _PanelAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PanelAction({required this.icon, required this.label, required this.onTap});

  /// Desenha o ícone e o rótulo dentro de uma área com efeito de toque.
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
