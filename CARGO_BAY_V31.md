# BLAST GRID V3.1 — Cargo Bay Realistic

Revisão artística para homologação. [Comparar antes e depois no navegador](.godot/qa/cargo31_compare.html). A página usa os pares de PNG na pasta local ignorada pelo Git. Mantenha os arquivos juntos.

## O que mudou

- Contêineres fixos com nervuras, travas verticais, perfis de proteção, cantos vazados, plaquetas, riscos, pontos de óxido e três acabamentos. As caixas destrutíveis usam a malha Quaternius Prop_Crate4 com fechos, cintas e aviso triangular âmbar. Cada tampa acompanha a caixa quando ela é destruída.
- Esteiras com cilindros, juntas, motores, engrenagens estáticas, balizas e trilhos. O shader desloca as placas e os indicadores a 1,15 m/s em sentidos opostos. O movimento físico continua no sistema da V3.0.
- Piso com acabamento PBR procedural, normais, juntas, fixadores, manchas, drenagem, trilhas e pintura gasta. O perímetro ganhou passarelas em desnível, colunas, tubulações, reforços de guindastes, cabos e luminárias. Três luzes locais sem sombras complementam o sol. A qualidade reduzida dispensa essas luzes, sombras direcionais, faíscas, cabos e parte do detalhamento.
- Stalker quadrúpede com pernas articuladas em pares diagonais, carapaça segmentada, presas e sensores. Juggernaut com pistões, punhos, grelhas, visor e proteção do reator. O núcleo progride de amarelo para laranja e vermelho, com faíscas no último estágio e ciano na recuperação por superaquecimento. Ground Shock tem anéis e faíscas, a investida tem marcação direcional e Magnetic Pulse tem um anel de contração.
- O aviso do chute usa duas setas pulsantes na direção do golpe. O modelo avança e recua no impacto, com faíscas de trajetória determinada. O som e o deslizamento da bomba usam os sistemas originais.

## Comparação medida

Godot 4.7.2, Forward Mobile, D3D12, GeForce RTX 3060 Ti, 1366 × 768, semente 42. Cada par mostra V3.0 → V3.1. Os tempos de GPU são medianas de 30 amostras do viewport depois de 30 quadros de aquecimento. A memória corresponde ao contador de vídeo total do Godot, arredondado em MiB. Primitivas são as reportadas pelo renderizador, incluindo passes adicionais.

| Cena | Chamadas | Primitivas | GPU em ms | Memória em MiB |
|---|---:|---:|---:|---:|
| [Partida](.godot/qa/cargo31_gameplay.png) | 97 → 117 | 112.800 → 133.424 | 0,258 → 0,432 | 260 → 262 |
| [Arena](.godot/qa/cargo31_overview.png) | 154 → 199 | 213.242 → 289.742 | 0,230 → 0,930 | 260 → 262 |
| [Esteira](.godot/qa/cargo31_conveyor.png) | 89 → 104 | 123.860 → 134.104 | 0,759 → 1,217 | 260 → 262 |
| [Stalker](.godot/qa/cargo31_stalker.png) | 83 → 91 | 66.378 → 86.610 | 0,228 → 1,031 | 260 → 262 |
| [Juggernaut](.godot/qa/cargo31_juggernaut.png) | 97 → 107 | 102.990 → 137.378 | 0,726 → 1,187 | 229 → 231 |
| [Combate](.godot/qa/cargo31_combat.png) | 105 → 132 | 97.404 → 150.180 | 0,651 → 0,800 | 229 → 232 |
| [Reduzido](.godot/qa/cargo31_low.png) | 97 → 117 | 67.942 → 74.870 | 0,277 → 0,633 | 261 → 261 |

Partida, combate e reduzido usam a câmera normal. Os demais enquadramentos facilitam a inspeção. Todas as cenas foram controladas pelo roteiro. Em combate a imagem anterior mostra a recuperação e a nova registra a onda ativa, o que limita a comparação direta do custo do efeito. As medições de GPU variaram entre rodadas. A cena inicial ganhou 18,3% de primitivas e 20 chamadas. A divisão espacial dos lotes diminuiu o custo fora de quadro. O modo reduzido usa 44% menos primitivas que o normal na V3.1. Faltam medições de FPS, memória e temperatura em celulares e tablets reais.

## Integridade e testes

A assinatura SHA-256 dos volumes estáticos, transformações, dimensões, camadas, máscaras, grupo destrutível e mapa de esteiras foi igual nas duas versões, em qualidade normal e reduzida. Valor obtido `9df1d92ee08e956c30dfc545a685f38c249abbdd211a6845bbfc47df61150138`.

Passaram 99 verificações de integração, 56 de tutorial e blindagem, 43 de navegação em cada uma das quatro sementes e 50 de Cargo Bay. Total de 377, sem falhas. Incluem conclusão dirigida dos três setores, fuga, chute, esteiras, habilidades, extração e persistência. O Godot headless registrou erro ao ler certificados do Windows. O teste gráfico executou sem erros de script.

### Simulação prolongada

As primeiras faíscas com CPUParticles3D coincidiram com divergências em três sementes. Após a substituição por MultiMesh com trajetórias fixas, as quatro rodadas finais reproduziram as métricas da [V3.0](CARGO_BAY_V3.md). Foram 30 minutos simulados, com 300 bombas, ASH invulnerável na amostra de movimentação e chefe isolado por estágio.

| Semente | Maior pausa em quadros | Robôs | Caixas | Pontuação | Ataques por estágio |
|---|---:|---:|---:|---:|---|
| 42 | 44 | 9 | 15 | 5.350 | 2 / 2 / 4 |
| 81 | 53 | 11 | 14 | 6.700 | 2 / 5 / 2 |
| 456 | 42 | 9 | 15 | 5.050 | 2 / 3 / 5 |
| 789 | 76 | 6 | 13 | 4.250 | 1 / 5 / 4 |

## Arquivos e licenças

- Alterados em `scripts/environment`, `cargo_art.gd`. Criados `freight_work.gd`, `cargo_deck.gdshader` e `freight_belt.gdshader`.
- Alterados em `scripts/enemies`, `stalker.gd`, `juggernaut.gd` e `juggernaut_shell.gd`. Criado `stalker_shell.gd`.
- Criado `scripts/components/cargo_fx.gd`. Alterados os pontos de apresentação em `scripts/systems/bomb_tactics.gd` e o roteiro `tests/cargo_capture.gd`. O argumento de usuário `cargo31` seleciona o prefixo das capturas.
- Os módulos Quaternius do Modular Sci-Fi MegaKit Standard são CC0 1.0 e vêm de `assets/lab23/equipment.res`. [Licença local](LICENSE_QUATERNIUS.txt) e [inventário](THIRD_PARTY_ASSETS.md). O Cryo Pod da Mint foi avaliado e descartado para este setor por ser uma cápsula de laboratório de 19.962 triângulos. Nenhum novo recurso externo foi incorporado. As novas malhas e os materiais procedurais são gerados pelo código do projeto.

## Pendências de arte

Os dois robôs continuam provisórios. Para aprovação de aquisição ou produção, priorizar um cão robótico militar com rig quadrúpede e animações de corrida, bote e recuo, e um mecha de assalto sobre esteiras com pistões articulados, encaixes de efeitos, reator separado e animações de impacto e sobrecarga. Para o ambiente, procurar um conjunto modular de contêineres militares nervurados com ferragens e decalques, uma ponte rolante com talha, uma esteira de roletes com motorredutor e um pacote de oficina com paleteira, bancadas e racks de manutenção militar. Preferir glTF/GLB com níveis de detalhe, mapas PBR compartilhados até 1K e licença que autorize distribuição no jogo.

Validar visualmente a distinção entre depósitos e caixas, o aviso de chute sem texto, a silhueta do Stalker perto de caixas e a leitura dos ataques na tela de um telefone. Branch `desenvolvimento-fase-02`, HEAD `750e06d`. Sem commit, push, merge ou alteração de `project.godot`.
