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

## Gridstalker reservado

`assets/enemies/gridstalker/gridstalker.glb` é um modelo personalizado produzido no Meshy pelo desenvolvedor. Reservado para uma fase futura, sem integração ao Setor 03. O plano de geração deste arquivo ainda não foi confirmado.

SHA-256 `E9B125B10F735DDDC3BD219A9664A42BD555F82DAF65A3627FF5DB6DDD09B340`
