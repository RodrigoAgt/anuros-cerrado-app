"""
Gera um WAV de teste a 44100 Hz e calcula o mel-espectrograma de referência
com librosa usando os parâmetros exatos do treino.
Salva:
  - tools/test_audio_44100.wav   (entrada para o Dart)
  - tools/reference_mel.bin      (float32 flat, shape 3×128×2363)
  - tools/reference_mel_stats.txt
"""
import struct, wave, math, pathlib
import numpy as np
import librosa

OUT = pathlib.Path(__file__).parent

# ── Parâmetros do treino ────────────────────────────────────────────────────
SR_IN  = 44100
SR_OUT = 22050
DUR    = 3
N_MELS = 128
N_FFT  = 512
HOP    = 28
FMIN   = 1.0
FMAX   = 10000.0

# ── 1. Gerar áudio sintético: soma de 3 senóides (440, 880, 2000 Hz) ────────
t = np.linspace(0, DUR, SR_IN * DUR, endpoint=False)
audio = (
    0.4 * np.sin(2 * np.pi * 440  * t) +
    0.3 * np.sin(2 * np.pi * 880  * t) +
    0.3 * np.sin(2 * np.pi * 2000 * t)
)
audio = (audio * 32767).astype(np.int16)

wav_path = OUT / "test_audio_44100.wav"
with wave.open(str(wav_path), 'w') as wf:
    wf.setnchannels(1)
    wf.setsampwidth(2)
    wf.setframerate(SR_IN)
    wf.writeframes(audio.tobytes())
print(f"WAV gerado: {wav_path}")

# ── 2. Pipeline de pré-processamento (igual ao treino) ─────────────────────
y = audio.astype(np.float32) / 32768.0             # normalizar
y = librosa.resample(y, orig_sr=SR_IN, target_sr=SR_OUT)

# Pad/cortar para 3s exatos
target = SR_OUT * DUR  # 66150
if len(y) < target:
    y = np.pad(y, (0, target - len(y)))
else:
    y = y[:target]

mel = librosa.feature.melspectrogram(
    y=y, sr=SR_OUT,
    n_fft=N_FFT, hop_length=HOP, n_mels=N_MELS,
    fmin=FMIN, fmax=FMAX, power=2.0,
)
mel_db = 10.0 * np.log10(mel + 1e-10)
mel_norm = (mel_db - mel_db.mean()) / (mel_db.std() + 1e-6)

print(f"Shape mel librosa: {mel_norm.shape}  (esperado: (128, 2363))")

# Replicar 3 canais → (3, 128, 2363)
tensor = np.stack([mel_norm, mel_norm, mel_norm], axis=0).astype(np.float32)

ref_path = OUT / "reference_mel.bin"
tensor.tofile(ref_path)
print(f"Referência salva: {ref_path}")

stats_path = OUT / "reference_mel_stats.txt"
with open(stats_path, 'w') as f:
    f.write(f"shape: {tensor.shape}\n")
    f.write(f"mean:  {tensor.mean():.6f}\n")
    f.write(f"std:   {tensor.std():.6f}\n")
    f.write(f"min:   {tensor.min():.6f}\n")
    f.write(f"max:   {tensor.max():.6f}\n")
    f.write(f"primeiros 5 valores (canal 0, mel 0): {tensor[0,0,:5].tolist()}\n")

print(open(stats_path).read())
