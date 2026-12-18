# BLAST GRID — procedência e licenças dos recursos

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

## V3.2 — Enemy Evolution | Meshy

Em 17/12/2026, o desenvolvedor do BLAST GRID confirmou ter gerado os três modelos com sua assinatura paga do Meshy, ativa nessa data. Os GLBs foram fornecidos pelo próprio desenvolvedor. A informação sobre o plano é declaratória. O campo de gerador nos três GLBs é `meshy-serving/remesh xremesh`.

| Personagem e arquivo original | Situação em 17/12/2026 |
|---|---|
| Stalker — `assets/enemies/stalker/stalker.glb` | Integrado ao Cargo Bay |
| Juggernaut X-02 Armed — `assets/enemies/juggernaut/juggernaut_armed.glb` | Integrado ao Cargo Bay |
| Juggernaut Hexapod — `assets/enemies/juggernaut/juggernaut_hexapod.glb` | Inspecionado e reservado, sem integração ao jogo |

**Condições comerciais.** Consulta em 17/12/2026 aos [Termos de Uso do Meshy](https://www.meshy.ai/terms-of-use), versão de 04/12/2026, seções 2.2–2.4 e 3.1–3.4, e à [orientação oficial sobre titularidade](https://help.meshy.ai/en/articles/10137554-what-is-the-ownership-of-the-generated-models). Entre Meshy e cliente, o cliente pago detém os direitos sobre os resultados gerados na medida permitida pela lei. Com o plano declarado, isso dá suporte à adaptação e distribuição comercial dos modelos no BLAST GRID. A exigência de crédito sob CC BY 4.0 da seção 3.2 se refere ao plano gratuito. A menção ao Meshy aqui documenta a origem.

O desenvolvedor precisa deter as permissões relativas às entradas usadas, incluindo imagens de referência, e respeitar direitos de terceiros. Eventuais componentes do serviço têm licença limitada à incorporação necessária ao resultado. A seção 2.4 protege identificadores de geração por IA. Os originais foram preservados. Se o titular tiver compartilhado os resultados publicamente na Meshy Community, inclusive por outra parte do serviço que publique nessa comunidade, a seção 3.3 disponibiliza esses modelos ao público sob CC0 1.0. Não foi verificado o histórico de publicação, o conteúdo das referências ou a existência de condições contratuais individuais. Não se afirma exclusividade. Recomenda-se guardar comprovantes da assinatura, datas de geração e configurações de publicação.

Os derivados locais `*_rig32.res` e `*_rig32_low.res` contêm pesos e mapas redimensionados. O esqueleto e as poses são gerados no projeto. Nenhum pacote de animações externo foi adicionado.

## Gridstalker — Biogenesis

`assets/enemies/gridstalker/gridstalker.glb` é um modelo personalizado produzido no Meshy pelo desenvolvedor. Usado apenas no Setor 04. Os dois derivados locais são reconstruídos com `tools/bake_gridstalker.gd`. O desenvolvedor confirmou em 18/12/2026 que gerou o Gridstalker sob o plano pago do Meshy.

SHA-256 `E9B125B10F735DDDC3BD219A9664A42BD555F82DAF65A3627FF5DB6DDD09B340`

O GLB contém a malha e as texturas originais. As versões `gridstalker_rig32.res` e `gridstalker_rig32_low.res` usam o mesmo modelo, com pesos e mapas processados localmente. Para o original e os derivados, a declaração de plano pago é específica do Gridstalker. As condições do Meshy e as ressalvas de procedência estão documentadas na seção V3.2.

## Recursos acumulados de Biogenesis até a V4.3

| Recurso | Procedência e licença registrada |
| --- | --- |
| `assets/lab23/containment.res` | Quaternius, Modular Sci-Fi MegaKit Standard, CC0 1.0 conforme [declaração local](LICENSE_QUATERNIUS.txt). Usa Column_Pipes, Prop_Cable_3, Prop_PipeHolder e Prop_Vent_Wide, seus buffers e mapas PaddedWall, Trim_01, Trim_02 e Trim_03. |
| `assets/audio/bio41/bank.res` | Síntese local pelo código do projeto em `tools/score41.js`. Contém 22 efeitos, incluindo `blast`, compartilhado pelos quatro setores. O gerador não usa amostras externas. |
| `breach.res`, `predator.res` e `nightmare.res` | Síntese local pelo mesmo gerador. Trilhas históricas da V4.1, fora da seleção de músicas em uso na V4.3. |
| `assets/audio/music/heavy_battle_.ogg` e `boss.wav` | Faixas já presentes em `41f1c5d`, reutilizadas no Setor 04. Autoria e licença específicas não identificadas no repositório. As sugestões do [README de música](assets/audio/music/README.md) não comprovam a origem dos arquivos. |

### Reconstrução em uma cópia de trabalho limpa

O Godot pode executar o jogo com os recursos já convertidos. Para reconstruí-los, use Godot 4.7.2 na raiz de uma cópia separada. O Node.js só é necessário para a síntese offline. Os comandos de conversão regravam os derivados.

```text
godot --headless --import
godot --headless --script res://tools/bake_gridstalker.gd
godot --headless --script res://tools/bake_bio41.gd
node tools/score41.js
godot --headless --script res://tools/bake_score41.gd
```

O conversor do Gridstalker herda `tools/bake_enemy32.gd`. A conversão do cenário usa `scripts/environment/bake_lab.gd` e os originais selecionados em `assets/external/quaternius/`. Os PCM intermediários em `.godot/qa/biogenesis41/pcm/` e os PNGs extraídos do GLB são regeneráveis. O Hexapod reservado não participa da compilação nem da reconstrução.
