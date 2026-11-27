import 'dart:math' as math;
import 'dart:typed_data';
import 'package:fftea/fftea.dart';

/// Reproduz exatamente o pipeline do treino (librosa):
/// sample_rate=22050, duration=3s, n_mels=128, n_fft=512,
/// hop_length=28, fmin=1, fmax=10000, power=2.0
/// Saída: Float32List com shape (3, 128, 2363) em ordem CHW.
class MelSpectrogramService {
  static const int sampleRate = 22050;
  static const int targetSamples = 22050 * 3; // 66150
  static const int nMels = 128;
  static const int nFft = 512;
  static const int hopLength = 28;
  static const double fmin = 1.0;
  static const double fmax = 10000.0;
  static const double power = 2.0;

  // Número de frames: floor((66150 - 512) / 28) + 1 = 2342... librosa usa center=True
  // com center=True: floor(66150 / 28) + 1 = 2363
  static const int nFrames = 2363;

  late final List<List<double>> _melFilterbank;
  late final FFT _fft;

  MelSpectrogramService() {
    _fft = FFT(nFft);
    _melFilterbank = _buildMelFilterbank();
  }

  /// Converte PCM 16-bit little-endian (bytes do WAV) para Float64 normalizado [-1, 1].
  /// Assume mono, já na sample rate correta após downsample.
  List<double> pcmBytesToFloat(Uint8List pcmBytes) {
    final samples = <double>[];
    for (int i = _dataStart(pcmBytes); i < pcmBytes.length - 1; i += 2) {
      final int16 = pcmBytes[i] | (pcmBytes[i + 1] << 8);
      final signed = int16 >= 0x8000 ? int16 - 0x10000 : int16;
      samples.add(signed / 32768.0);
    }
    return samples;
  }

  /// Downsample de 44100 → 22050 Hz por decimação simples (fator 2).
  List<double> downsample(List<double> samples) {
    final out = <double>[];
    final half = (_lpf.length - 1) ~/ 2;
    for (int i = 0; i < samples.length; i += 2) {
      double acc = 0.0;
      for (int k = 0; k < _lpf.length; k++) {
        final idx = i + k - half;
        if (idx >= 0 && idx < samples.length) acc += samples[idx] * _lpf[k];
      }
      out.add(acc);
    }
    return out;
  }

  /// FIR passa-baixa (sinc + janela de Hamming) antes da decimação, contra aliasing.
  static final List<double> _lpf = _buildLowpass(127, 11000.0, 44100.0);

  static List<double> _buildLowpass(int taps, double fc, double fs) {
    final m = taps - 1;
    final h = List<double>.filled(taps, 0.0);
    double sum = 0.0;
    for (int n = 0; n < taps; n++) {
      final x = n - m / 2.0;
      final sinc = x == 0.0
          ? 2.0 * fc / fs
          : math.sin(2.0 * math.pi * fc / fs * x) / (math.pi * x);
      h[n] = sinc * (0.54 - 0.46 * math.cos(2.0 * math.pi * n / m));
      sum += h[n];
    }
    for (int n = 0; n < taps; n++) {
      h[n] /= sum;
    }
    return h;
  }

  /// Onde começam as amostras PCM (pula o cabeçalho WAV, se houver).
  static int _dataStart(Uint8List b) {
    if (b.length > 12 && b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46) {
      for (int i = 12; i + 8 <= b.length && i < 200; i++) {
        if (b[i] == 0x64 && b[i + 1] == 0x61 && b[i + 2] == 0x74 && b[i + 3] == 0x61) {
          return i + 8;
        }
      }
    }
    return 0;
  }

  /// Ajusta para exatamente targetSamples (padding ou corte).
  List<double> fitLength(List<double> samples) {
    if (samples.length >= targetSamples) {
      return samples.sublist(0, targetSamples);
    }
    final padded = List<double>.filled(targetSamples, 0.0);
    for (int i = 0; i < samples.length; i++) {
      padded[i] = samples[i];
    }
    return padded;
  }

  /// Pipeline completo: bytes WAV 44100 Hz → tensor Float32 (3, 128, 2363).
  Float32List process(Uint8List wavBytes) {
    // 1. PCM bytes → float
    var samples = pcmBytesToFloat(wavBytes);
    // 2. Downsample 44100 → 22050
    samples = downsample(samples);
    // 3. Pad/cortar para 3s exatos
    samples = fitLength(samples);
    // 4. Mel-espectrograma
    final mel = _melSpectrogram(samples);
    // 5. Converter para dB
    _toDB(mel);
    // 6. Normalização z-score por amostra
    _zScoreNormalize(mel);
    // 7. Montar tensor (3, 128, 2363) — replicar canal
    return _toTensor(mel);
  }

  // ── Mel filterbank (replica librosa: escala Slaney + norm='slaney') ─────────

  List<List<double>> _buildMelFilterbank() {
    final int nFreqs = nFft ~/ 2 + 1; // 257

    // Escala Slaney (padrão do librosa, htk=False)
    const fSp = 200.0 / 3.0;
    const minLogHz = 1000.0;
    const minLogMel = minLogHz / fSp; // 15.0
    const logstep = 0.06875177742094912; // ln(6.4) / 27

    double hzToMel(double hz) {
      if (hz >= minLogHz) return minLogMel + math.log(hz / minLogHz) / logstep;
      return hz / fSp;
    }

    double melToHz(double mel) {
      if (mel >= minLogMel) return minLogHz * math.exp(logstep * (mel - minLogMel));
      return fSp * mel;
    }

    // nMels + 2 pontos igualmente espaçados na escala mel → Hz
    final melMin = hzToMel(fmin);
    final melMax = hzToMel(fmax);
    final melF = List<double>.generate(
      nMels + 2,
      (i) => melToHz(melMin + i * (melMax - melMin) / (nMels + 1)),
    );

    // Frequências centrais de cada bin FFT (em Hz, ponto flutuante)
    final fftFreqs = List<double>.generate(
      nFreqs,
      (k) => k * sampleRate / nFft,
    );

    // Construir filtros triangulares em Hz (como o librosa)
    // lower[k] = (fftFreq[k] - melF[m])   / (melF[m+1] - melF[m])
    // upper[k] = (melF[m+2] - fftFreq[k]) / (melF[m+2] - melF[m+1])
    // weight[k] = max(0, min(lower, upper))
    final filterbank = List.generate(nMels, (_) => List<double>.filled(nFreqs, 0.0));
    for (int m = 0; m < nMels; m++) {
      final f0 = melF[m];
      final f1 = melF[m + 1];
      final f2 = melF[m + 2];
      final dLow  = f1 - f0;
      final dHigh = f2 - f1;
      for (int k = 0; k < nFreqs; k++) {
        final fk = fftFreqs[k];
        final lower = (fk - f0) / (dLow  + 1e-10);
        final upper = (f2 - fk) / (dHigh + 1e-10);
        final w = math.max(0.0, math.min(lower, upper));
        filterbank[m][k] = w;
      }
    }

    // Normalização Slaney: dividir pelo bandwidth em Hz de cada filtro
    for (int m = 0; m < nMels; m++) {
      final enorm = 2.0 / (melF[m + 2] - melF[m]);
      for (int k = 0; k < nFreqs; k++) {
        filterbank[m][k] *= enorm;
      }
    }

    return filterbank;
  }

  // ── STFT + mel ───────────────────────────────────────────────────────────────

  /// Janela de Hann de tamanho nFft.
  static final List<double> _hannWindow = List.generate(
    nFft,
    (n) => 0.5 * (1.0 - math.cos(2.0 * math.pi * n / nFft)),
  );

  /// Retorna mel-espectrograma como lista[nMels][nFrames].
  List<List<double>> _melSpectrogram(List<double> samples) {
    final int nFreqs = nFft ~/ 2 + 1;

    // librosa com center=True: pad samples com nFft//2 em cada lado
    final int pad = nFft ~/ 2;
    final padded = List<double>.filled(samples.length + 2 * pad, 0.0);
    for (int i = 0; i < samples.length; i++) {
      padded[i + pad] = samples[i];
    }

    final mel = List.generate(nMels, (_) => List<double>.filled(nFrames, 0.0));
    final frame = Float64List(nFft);

    for (int t = 0; t < nFrames; t++) {
      final start = t * hopLength;
      // Aplicar janela de Hann
      for (int i = 0; i < nFft; i++) {
        final idx = start + i;
        frame[i] = idx < padded.length ? padded[idx] * _hannWindow[i] : 0.0;
      }

      // FFT
      final spectrum = _fft.realFft(frame);

      // Potência espectral (power=2.0)
      // fftea retorna Float64x2List: cada elemento tem .x=real, .y=imag
      final powerSpec = List<double>.filled(nFreqs, 0.0);
      for (int k = 0; k < nFreqs; k++) {
        final re = spectrum[k].x;
        final im = spectrum[k].y;
        powerSpec[k] = re * re + im * im;
      }

      // Aplicar filtros mel
      for (int m = 0; m < nMels; m++) {
        double val = 0.0;
        for (int k = 0; k < nFreqs; k++) {
          val += _melFilterbank[m][k] * powerSpec[k];
        }
        mel[m][t] = val;
      }
    }
    return mel;
  }

  void _toDB(List<List<double>> mel) {
    for (int m = 0; m < nMels; m++) {
      for (int t = 0; t < nFrames; t++) {
        mel[m][t] = 10.0 * math.log(mel[m][t] + 1e-10) / math.ln10;
      }
    }
  }

  void _zScoreNormalize(List<List<double>> mel) {
    double sum = 0.0;
    int count = nMels * nFrames;
    for (int m = 0; m < nMels; m++) {
      for (int t = 0; t < nFrames; t++) {
        sum += mel[m][t];
      }
    }
    final mean = sum / count;

    double sq = 0.0;
    for (int m = 0; m < nMels; m++) {
      for (int t = 0; t < nFrames; t++) {
        final d = mel[m][t] - mean;
        sq += d * d;
      }
    }
    final std = math.sqrt(sq / count) + 1e-6;

    for (int m = 0; m < nMels; m++) {
      for (int t = 0; t < nFrames; t++) {
        mel[m][t] = (mel[m][t] - mean) / std;
      }
    }
  }

  /// Monta tensor Float32 com shape (3, 128, 2363) em ordem CHW.
  Float32List _toTensor(List<List<double>> mel) {
    final tensor = Float32List(3 * nMels * nFrames);
    for (int c = 0; c < 3; c++) {
      final offset = c * nMels * nFrames;
      for (int m = 0; m < nMels; m++) {
        final rowOffset = offset + m * nFrames;
        for (int t = 0; t < nFrames; t++) {
          tensor[rowOffset + t] = mel[m][t].toDouble();
        }
      }
    }
    return tensor;
  }
}
