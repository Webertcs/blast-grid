# BLAST GRID V3.0 — Cargo Bay

Versão jogável para homologação em `desenvolvimento-fase-02`, sobre `750e06d`. A seleção lê diretamente a chave `laboratory.completed`. O resultado do laboratório oferece a próxima missão. Recordes, melhor tempo, estatísticas, replay e estrelas do novo setor usam a seção `cargo`. A regra de três estrelas continua sendo três vidas em até 240 segundos. A tela inicial da missão usa o aviso do HUD com os três objetivos.

## Arena

A grade 15 × 15 tem 27 módulos fixos, 22 caixas e duas faixas de transporte em sentidos opostos. A pista central cruza os depósitos. A faixa sul dá acesso a uma segunda rota junto à partida de ASH. A saída fica no extremo nordeste. O teste de caminhos chega às 176 células livres iniciais e às 198 após remover as caixas. A navegação dos dois primeiros setores conserva a malha anterior.

O piso, plataformas, portas, molduras, consoles, garras, barris e paredes usam a biblioteca Quaternius local em `assets/lab23/equipment.res`. As caixas, contêineres oliva com nervuras, braços, guindastes laterais, tubulações e sinalização usam a biblioteca de geometria e materiais do projeto. As malhas repetidas usam MultiMesh e o acabamento metálico usa ruído de 256 ou 128 pixels. O modo reduzido desliga as sombras da luz direcional. Não houve downloads ou edição dos assets originais.

## Combate

As propriedades exportadas `counts`, `evasion`, `kicks` e `conveyors` controlam a missão. S, H, T e K identificam os pontos de implantação. Quantidades adicionais dependem de posições livres com espaçamento seguro. Há quatro caixas de cura e as demais alternam capacidade e alcance. Foram preservados os bônus do sistema de coleta.

| Unidade | Quantidade | Percepção | Raio em metros | Reação em s | Intervalo de avaliação em s | Erro de fuga | Chute | Pontos |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Sentinel | 4 | 30% | 3,6 | 0,8–1,2 | 0,32 | 26% | 0 | 300 |
| Hunter | 3 | 55% | 5 | 0,5–0,9 | 0,24 | 17% | 0 | 500 |
| Titan | 3 | 40% | 4,2 | 0,7–1,1 | 0,29 | 22% | 25% | 800 |
| Stalker | 2 | 65% | 5,6 | 0,35–0,7 | 0,20 | 13% | 35% | 700 |
| Juggernaut | 1 | 50% | 5 | 0,5–0,8 | 0,30 | 20% | 32% | 4.000 |

A percepção é sorteada uma vez por bomba e por unidade dentro do raio. A previsão reaproveita a largura, o alcance físico e a varredura de obstáculos da explosão. A busca local explora até três passos e reavalia o abrigo. Um erro pode fazer a unidade perder a oportunidade de fuga. O Stalker tem dois pontos de resistência, usa a recuperação do Hunter e tenta antecipar o deslocamento de ASH em 32% das escolhas de alvo. Sua representação provisória usa o Hunter animado com placas e aletas verdes.

O chute exige alinhamento, caminho livre e pelo menos 0,56 s de pavio ao iniciar. O aviso dura 0,42 s. Há quatro segundos entre tentativas válidas, até três células por chute a 7,5 m/s e um único redirecionamento por bomba, incluindo pulso. O deslocamento reserva a próxima célula e mantém a instância de ASH, a capacidade, o pavio de dois segundos e a regra original de alcance. A explosão usa a posição física atual. As esteiras transportam ASH a 0,86 m/s, robôs comuns a 0,38 m/s e bombas a 1,15 m/s. O chefe fica ancorado. Uma bomba em trânsito termina o passo antes de aceitar outro comando. O pulso é independente da opção de chute.

### Juggernaut X-02

O modelo provisório é um blindado procedural com esteiras, ombreiras e reator emissivo substituível. Surge após o último robô com alerta sonoro, faixa animada e entrada vertical. O combate mantém a câmera e os controles. A derrota usa a explosão de chefe existente e libera a extração.

| Estágio | Blindagem | Velocidade | Intervalo após recuperação | Recuperação |
|---|---|---:|---:|---:|
| Heavy Assault | 16–11 | 1,42 | 3,3 s | 1,35 s |
| Tactical Offensive | 10–5 | 1,65 | 2,8 s | 1,60 s |
| Overdrive | 4–1 | 1,86 | 2,1 s | 2,35 s |

Ground Shock sinaliza um raio de 2,65 m e verifica cobertura. A partir do segundo estágio, Berserker Charge percorre até 7,5 m em linha reta com colisão e Magnetic Pulse tenta afastar até duas bombas em 4,3 m. Os ataques têm 1,15 s de aviso e são sequenciais. Overdrive muda a cor do núcleo e aumenta a agressividade. Durante o superaquecimento, o núcleo fica ciano e cada nova explosão vale dois pontos. O chefe aceita dano em todos os estágios e não causa dano por contato durante a recuperação.

## Verificação

Godot 4.7.2, 60 Hz fixos, salvamentos temporários em subpastas de `.godot/qa`. As 327 verificações preexistentes passaram, sendo 99 de integração, 56 de tutorial e blindagem e quatro rodadas de 43 de navegação. As 50 novas passaram, incluindo estado legado, fuga, colisões, corrente após chute, explosão em trânsito, contramão na esteira, poderes, pontuação, extração e persistência. A conclusão dirigida injeta danos e posiciona ASH. O ambiente headless registrou erro de leitura dos certificados do Windows e aviso pontual de capacidade de tarefas do Jolt na rodada 81 anterior ao Cargo Bay. Nenhum erro de script na validação final.

| Semente | Maior pausa em quadros | Bombas | Robôs eliminados | Caixas abertas | Ataques do chefe por estágio |
|---|---:|---:|---:|---:|---|
| 42 | 44 | 75 | 9 | 15 | 2 / 2 / 4 |
| 81 | 53 | 75 | 11 | 14 | 2 / 5 / 2 |
| 456 | 42 | 75 | 9 | 15 | 2 / 3 / 5 |
| 789 | 76 | 75 | 6 | 13 | 1 / 5 / 4 |

Por semente foram 180 s de navegação dos 12 robôs com o sistema de combate e transporte suspenso, 180 s com ASH invulnerável, direção de toque aleatória e bombas, depois 30 s por estágio com o chefe isolado e blindagem ajustada. O limite de travamento foi 90 quadros sem sair do raio de 0,22 m. Total de 30 minutos simulados. Nenhuma rodada aleatória comprovou vitória completa em condições normais.

### Capturas controladas

Os dez PNGs estão em `.godot/qa`. O roteiro congela a física, ajusta a câmera e prepara atores, aviso de chute e estágios. A captura de chute mostra a aproximação. As imagens dos poderes mostram suas áreas de aviso.

| Arquivo | Cena | Chamadas | Primitivas | GPU mediana em ms |
|---|---|---:|---:|---:|
| cargo03_overview.png | Arena | 154 | 213242 | 0,229 |
| cargo03_gameplay.png | Partida | 97 | 112800 | 0,258 |
| cargo03_stalker.png | Stalker | 83 | 66378 | 0,229 |
| cargo03_bomb_kick.png | Chute | 91 | 131414 | 0,861 |
| cargo03_conveyor.png | Esteira | 89 | 123860 | 0,270 |
| cargo03_juggernaut.png | Entrada | 97 | 102990 | 0,789 |
| cargo03_boss_phase1.png | Ground Shock | 99 | 104918 | 0,717 |
| cargo03_boss_phase2.png | Berserker Charge | 99 | 103998 | 0,727 |
| cargo03_boss_phase3.png | Magnetic Pulse em Overdrive | 103 | 93520 | 0,708 |
| cargo03_low.png | Reduzido | 97 | 67942 | 0,494 |

GeForce RTX 3060 Ti, D3D12, Forward Mobile, janela solicitada de 1366 × 768, 30 amostras após 30 quadros. Os tempos do viewport variaram entre execuções. O modo reduzido diminuiu a geometria e teve tempo medido maior nessa amostra. Essas medições não estimam FPS de uma partida ou desempenho móvel.

## Arquivos e homologação

Criados, além deste relatório, sob a raiz do projeto

- `scenes/levels/cargo_level_03.tscn`, `scripts/levels/cargo_level_03.gd`, `scripts/environment/cargo_art.gd`.
- Em `scripts/systems`, os scripts `cargo_session.gd`, `bomb_motion.gd`, `bomb_tactics.gd` e `conveyors.gd`.
- Em `scripts/enemies`, os scripts `stalker.gd`, `juggernaut.gd` e `juggernaut_shell.gd`. Em `scripts/ui`, o alerta `cargo_alert.gd`.
- Em `tests`, os roteiros `cargo.gd`, `cargo_sim.gd` e `cargo_capture.gd`. Usar o isolamento de `tests/README.md`, com limite de 112000 quadros para simulação e renderização gráfica para capturas.

Modificados sob `scripts`

- `components/game_progress.gd` e `components/game_presentation.gd`.
- `enemies/sentinel.gd`, `enemies/hunter.gd` e `enemies/titan.gd`.
- `systems/arena_grid.gd` e `systems/bomb_system.gd`.
- `ui/blast_menu.gd`, `ui/mission_result.gd` e `ui/pause_menu.gd`.

Git permanece no checkpoint, sem commit, push ou merge. A alteração local anterior de `project.godot` permanece intacta. As capturas estão no diretório ignorado pelo Git.

Recomenda-se produzir modelos animados exclusivos para Stalker e Juggernaut, além de `assets/audio/music/cargo.ogg` e `assets/audio/music/juggernaut.ogg`, já procurados pelo carregador. Até lá são usadas as músicas existentes. Para substituir os efeitos sintetizados, preparar WAVs para kick, shock, charge, pulse, overdrive, boss_arrival e boss_destroy e conectá-los às respectivas chaves de áudio.

Pendências de homologação humana incluem completar uma partida sem assistência, medir frequência real de chutes e pulsos, avaliar a visibilidade atrás de contêineres, calibrar tempo para três estrelas e cura, ouvir a mixagem, validar teclado e toque em partida e medir estabilidade, temperatura e legibilidade em celulares e tablets reais.
