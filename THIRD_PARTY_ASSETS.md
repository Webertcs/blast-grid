# BLAST GRID — fontes do laboratório da V2.3

## Modular Sci-Fi MegaKit Standard — Quaternius

- [Página oficial](https://quaternius.itch.io/modular-sci-fi-megakit) · [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/)
- Originais em `assets/external/quaternius`. [Declaração CC0 do pacote Standard](LICENSE_QUATERNIUS.txt).
- Dos 190 glTF examinados, foram selecionadas as seguintes malhas. As contagens correspondem a uma instância antes de sombras.

| Uso | Nome no pacote | Triângulos |
|---|---|---:|
| Piso | Platform_DarkPlates | 16 |
| Piso | Platform_3Plates | 16 |
| Recipiente destrutível | Prop_Crate4 | 972 |
| Terminal | Prop_Computer | 519 |
| Reservatório | Prop_Barrel_Large | 502 |
| Grade | Prop_Vent_Big | 328 |
| Suporte | Column_Round | 572 |
| Parede norte | WallBand_Straight | 10 |
| Batente | Door_Frame_Square | 280 |
| Folha da porta | Door_Metal | 16 |
| Revestimento lateral | ShortWall_MetalPlates_Straight | 4 |
| Controle de acesso | Prop_AccessPoint | 738 |
| Garra de bancada (V2.3.1) | Prop_Clamp | 433 |
| Suporte experimental (V2.3.1) | Prop_ItemHolder | 198 |
| Ventilação dos servidores (V2.3.1) | Prop_Vent_Small | 210 |

Na V2.3.1, as três peças adicionais vêm do mesmo pacote Standard CC0. Compartilham os mapas de textura já utilizados. A malha Door_Metal compõe os acessos laterais. A porta móvel de extração usa geometria própria nos dois setores.

As referências de imagem são resolvidas em memória a partir de `Textures`. Foram usados os conjuntos T_Trim_01 e T_Trim_02 com cor neutra, normais e ORM, além de T_Decals. Os monitores usam um shader próprio de telemetria ilustrativa. Os módulos de piso de 4 × 4 foram dimensionados para a grade do jogo. As paredes laterais e a parede norte têm pivôs deslocados na origem e foram recentralizadas pela caixa delimitadora.

## Sci-Fi Cryo Pod — Mint

- [Página oficial](https://mint.gg/free-3d-models/sci-fi-cryo-pod) · [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/)
- Original em `assets/external/cryo_pod/sci-fi-cryo-pod.glb`. A licença abrange a malha e os três mapas incorporados de cor, ORM e normal.
- 19.962 triângulos, um material opaco, dimensões de aproximadamente 1,125 × 1,890 × 0,881 m em X/Y/Z. Uma unidade na estação sudoeste, escalada uniformemente e inclinada para a câmera.

## Conversão local

O arquivo `assets/external/.gdignore` mantém a coleção original fora da importação automática, inclusive FBX, OBJ e variantes não selecionadas. Não incluir essa pasta em filtros de exportação de arquivos brutos. A biblioteca de execução `assets/lab23/equipment.res` contém apenas malhas e materiais selecionados, sem física. Os mapas têm mipmaps e limite de 1024 px para os acabamentos e 512 px para a cápsula e decalques.

Para reconstruir a biblioteca com os originais presentes, execute na raiz com Godot 4.7.2:

```sh
godot --headless --script res://scripts/environment/bake_lab.gd
```

A conversão substitui apenas a biblioteca derivada. O jogo carrega a biblioteca pronta.

O Git contém todos os insumos de conversão da V2.3.1, incluindo 15 pares glTF/BIN, sete texturas PNG e o GLB da cápsula. A coleção completa permanece local. Ao acrescentar módulos ao conversor, inclua explicitamente no Git as novas dependências ignoradas em `assets/external/quaternius`.
