# Anuros do Cerrado

App Android (Flutter + ONNX Runtime) que identifica, a partir do som, vocalizações de cinco espécies de anuros do Cerrado. Projeto de TCC em Ecologia e Análise Ambiental (UFG).

A gravação, o espectrograma e a inferência rodam no aparelho, sem internet. O mapa precisa de internet só para desenhar os blocos do OpenStreetMap.

## Espécies

| Código | Espécie |
|---|---|
| LEPPOD | *Leptodactylus podicipinus* |
| DENMIN | *Dendropsophus minutus* |
| PHYALB | *Physalaemus albonotatus* |
| PITAZU | *Pithecopus azureus* |
| PHYCUV | *Physalaemus cuvieri* |

## Como funciona

1. Áudio mono de 3 s a 22.050 Hz.
2. Mel-espectrograma (128 bandas, `n_fft` 512, `hop` 28, 1 a 10.000 Hz, potência), em dB, com z-score por amostra, repetido em 3 canais.
3. EfficientNet-B0 (treinada com a biblioteca `timm`) exportada para ONNX, com saída multirrótulo (sigmoide por espécie, limiar 0,5).

O pré-processamento em Dart (`lib/services/melspectrogram_service.dart`) reproduz o do treino. Qualquer diferença nele reduz o desempenho.

## Dados e resultados

Treino e avaliação com o [AnuraSet](https://doi.org/10.5281/zenodo.8342596) (Cañas et al., *Scientific Data*, 2023), sites INCT17 e INCT41. Os dados não estão neste repositório.

O modelo do app é a versão final do treino com trechos de várias espécies, fundos reais e degradações de áudio (ruído, reverberação, filtros). Resultados medidos em três rodadas de treino com sementes diferentes:

- Teste oficial (uma espécie por trecho), F1 macro: 0,912 ± 0,011.
- Holdout com 2 e 3 espécies simultâneas, F1 macro: 0,935 e 0,927.
- Em ruído de 5 dB, F1 macro de 0,85 a 0,90, contra 0,66 do modelo anterior.

Limitações:

- Quatro das cinco espécies foram avaliadas em um único local (INCT17). Em um site independente (INCT20955), a precisão se manteve alta, mas o recall caiu para cerca de 48% (PHYCUV) e 21% (DENMIN).
- Os falsos alarmes em fundos sem sapo ficam em torno de 5%, e em fundos com outras espécies, em torno de 15%.
- As diferenças de 1 a 2 pontos entre variantes de treino estão dentro da variação entre rodadas.

## Executar

```bash
flutter pub get
flutter run
```

Precisa de um aparelho Android com depuração USB. O modelo fica em `assets/models/`.

## Licença

A definir.
