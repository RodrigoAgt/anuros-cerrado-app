"""Compara reference_mel.bin (librosa) vs dart_mel.bin (Dart)."""
import numpy as np, pathlib

d = pathlib.Path(__file__).parent

ref  = np.fromfile(d / 'reference_mel.bin', dtype=np.float32).reshape(3, 128, 2363)
dart = np.fromfile(d / 'dart_mel.bin',      dtype=np.float32).reshape(3, 128, 2363)

diff = np.abs(ref - dart)
print(f"Diferença máxima : {diff.max():.4f}")
print(f"Diferença média  : {diff.mean():.4f}")
print(f"Diferença mediana: {np.median(diff):.4f}")
print()

# primeiros 5 valores do canal 0, mel band 0
print("Canal 0, mel 0 — primeiros 5:")
print(f"  librosa: {ref[0,0,:5].tolist()}")
print(f"  dart:    {dart[0,0,:5].tolist()}")
print()

if diff.max() < 0.5:
    print("OK — diferença aceitável para implementação manual de mel.")
elif diff.max() < 2.0:
    print("AVISO — diferença moderada, verificar filtros mel ou janela.")
else:
    print("ERRO — diferença grande, pipeline provavelmente errado.")
