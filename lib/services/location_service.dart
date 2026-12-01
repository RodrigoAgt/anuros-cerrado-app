import 'package:geolocator/geolocator.dart';

/// Localização real via GPS. Se a permissão for negada ou o serviço estiver
/// desligado, os métodos retornam null — quem chamar decide salvar sem
/// coordenada e avisar o usuário (não lança exceção).
class LocationService {
  /// Confere se o GPS está ligado e pede a permissão se ainda não foi dada.
  /// Devolve true só quando há permissão (sempre ou durante o uso do app).
  Future<bool> _ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  /// Retorna a posição atual, ou null se permissão/serviço indisponível.
  Future<Position?> getCurrentPosition() async {
    final granted = await _ensurePermission();
    if (!granted) return null;
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (_) {
      return null;
    }
  }
}
