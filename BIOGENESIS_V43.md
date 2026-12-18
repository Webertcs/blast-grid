# BLAST GRID — V4.3 Gridstalker Nightmare

Homologação local de 18/12/2026 em Godot 4.7.2. Base `41f1c5d` na branch `desenvolvimento-fase-02`. A referência humana de 04:44, 17.525 pontos e uma vida restante corresponde à versão anterior.

## Combate

O seletor anterior oferecia seis habilidades, sem disparo de longo alcance. O disparo comum verifica explicitamente o script de Sentinel. O salto recebia peso 10 atrás de cobertura e podia furar o filtro de repetição. Agora o seletor considera distância, visibilidade, espaço, histórico das três últimas preparações e recargas independentes. Exige duas outras ativações entre saltos. Permite no máximo duas seleções seguidas de garras. A movimentação fica separada da preparação.

Distribuí os 26 pontos entre Hunter (26–19), Phantom (18–10) e Nightmare (9–1). Mantive velocidades e dano por impacto. A camuflagem pode levar a garras ou laser. Em Berserk, após recuperação de uma investida ou salto, o chefe pode combinar o ataque com garras ou laser. A exaustão permite dano duplo por bomba.

Laser Strike adquire o alvo a até 16 m e percorre o corredor até a borda ou o primeiro bloqueio sólido. O aviso dura 1,12 s e a recarga, 7,6 s. A direção trava na preparação. A execução verifica novamente portas e obstáculos sem ampliar a área anunciada. Caixas são atravessadas e recebem uma única recompensa por destruição. Bombas entram na fila normal de explosões. ASH recebe um único teste de dano por disparo, sujeito à invulnerabilidade. A carga e o impacto reaproveitam sons do projeto.

[Preparação](.godot/qa/biogenesis43/laser_strike_warning.png) · [Disparo](.godot/qa/biogenesis43/laser_strike.png)

Nightmare convoca uma dupla real com aviso de 1,65 s. A reserva e a chegada verificam as posições. Se uma ficar perigosa, a chegada é reagendada. A perseguição contínua é específica dos reforços. Cada um vale 700 pontos. Reforços pendentes ou vivos impedem a extração, mesmo com o chefe morto. A convocação do Setor 03 permanece intacta.

## Duelos autônomos anteriores ao Overload

16 duelos com dano normal, sem proteção ou ordens de ataque. O bot começa diretamente no chefe, sem os recursos coletados na primeira onda. Os perfis diferem no uso da corrida e na reação aos avisos. Resultados de bots não medem a dificuldade humana.

| Habilidade | Ativações | Por minuto de combate |
| --- | ---: | ---: |
| Energy Claws | 24 | 1,02 |
| Phantom Dash | 35 | 1,49 |
| Predator Leap | 55 | 2,34 |
| Laser Strike | 55 | 2,34 |
| Phantom Legion | 59 | 2,51 |
| Shadow Cloak | 79 | 3,36 |
| Berserk Mode | 8 | 0,34 |

Em 1.410,9 s de combate, 315 ativações, 55 disparos efetivos e 8 perdas de vida pelo laser. Em 14 duelos houve disparo. Os dois restantes terminaram no primeiro estágio. O salto ocupou 17,5% das ativações. A única repetição adjacente foi um par de garras. Não houve saltos consecutivos. O maior intervalo em caça foi de 7,12 s, incluindo observação e flanco. O maior intervalo entre inícios de ataques foi de 11,85 s, incluindo execução e recuperação. O chefe passou 26,8% do tempo em recuperação e 14,1% em perseguição direta.

| Perfil | Semente | Estágio máximo | Saltos | Disparos | Vidas perdidas por laser | Stalkers | Contra-ataques | Extração |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Normal | 42 | 2 | 3 | 1 | 0 | 0 | 2 | Não |
| Normal | 81 | 2 | 4 | 2 | 1 | 0 | 2 | Não |
| Normal | 456 | 1 | 2 | 0 | 0 | 0 | 0 | Não |
| Normal | 789 | 1 | 2 | 0 | 0 | 0 | 0 | Não |
| Corrida | 42 | 3 | 3 | 5 | 1 | 2 | 4 | Não |
| Corrida | 81 | 3 | 5 | 6 | 1 | 2 | 5 | Não |
| Corrida | 456 | 2 | 4 | 2 | 0 | 0 | 1 | Não |
| Corrida | 789 | 3 | 4 | 3 | 0 | 2 | 7 | Não |
| Corrida | 137 | 2 | 2 | 3 | 2 | 0 | 3 | Não |
| Corrida | 231 | 2 | 4 | 2 | 1 | 0 | 4 | Não |
| Corrida | 321 | 3 | 3 | 4 | 0 | 2 | 3 | Não |
| Corrida | 882 | 3 | 4 | 6 | 1 | 2 | 9 | Sim |
| Corrida | 18 | 3 | 3 | 7 | 1 | 2 | 6 | Sim |
| Corrida | 53 | 2 | 3 | 3 | 0 | 0 | 0 | Não |
| Corrida | 260 | 3 | 5 | 7 | 0 | 2 | 5 | Sim |
| Corrida | 12 | 3 | 4 | 4 | 0 | 2 | 6 | Sim |

Contra-ataques contam quadros com redução de blindagem durante a recuperação. Todas as oito entradas em Nightmare geraram dois Stalkers. Quatro duelos terminaram com três eliminações e extração. A semente 137 foi repetida com captura do último quadro, pois o laser fatal encerrava o registro antes de contabilizar o disparo. A repetição substituiu essa linha, sem aumentar a amostra.

## Validação inicial

776 verificações, zero falhas. Verify 99, tutorial_and_armor 56, navigation 172, cargo 50, enemy32 90, overdrive 71, biogenesis 92, cinematic41 66, predator42 15, global_blast 40, nightmare43 25. Os testes direcionados cobrem esquiva, fechamento de porta, dano único, recuperação, repetição, chegada insegura, HUD, pontuação e extração nas duas ordens de eliminação. Persistiu o aviso de certificados do Windows em modo headless. A execução gráfica não registrou erro de script.

Logs locais sob `.godot/qa/` nas pastas `nightmare43`, `lastFrame43`, `regression43` e `biogenesis43`. Para reproduzir, use um perfil isolado por execução com APPDATA e LOCALAPPDATA sob `.godot/qa/`. Execute `--headless --fixed-fps 60 --script res://tests/bio_sim.gd` com `-- duel`, `-- duel run` ou `-- duel run more`. Para homologação direta, use `--script res://tests/nightmare43.gd -- manual` no mesmo esquema de isolamento, em modo gráfico. Pressione RESUME para começar. O menu normal mantém a arena completa.

A comparação de 1.390 arquivos com o manifesto externo V41.csv não encontrou divergências nos assets, cenas, ambiente, project.godot e arquivos selecionados do Setor 03. Nenhum backup foi modificado.

## Laser Strike Overload — checkpoint final

Os 16 duelos acima documentam a versão aprovada antes da interação do laser com caixas e bombas. O teste adicional `tests/laser_overload.gd` coloca duas bombas em lados opostos de uma caixa, uma terceira fora do eixo e ASH atrás da caixa. Verifica a propagação além dos 16 m de aquisição, dano único, invulnerabilidade, pontuação, recompensa, detonação e bloqueio por parede. A explosão adjacente pode consumir o item gerado pela caixa conforme as regras normais. A proteção por porta fechada também é exercitada em `tests/nightmare43.gd`.

O efeito usa um núcleo pulsante e filamentos animados no shader. No modo normal, o feixe acrescenta refração, até duas luzes sem sombras, fumaça e um tremor curto. No modo reduzido, preserva o aviso e a largura de dano, com brilho simplificado e faíscas. A carga grave e o impacto usam os sons de carga e canhão já existentes.

As duas qualidades passaram nas 30 verificações adicionais em execução gráfica no PC com Forward Mobile e D3D12. Para gerar as capturas, execute `--fixed-fps 60 --resolution 1152x648 --script res://tests/laser_overload.gd -- capture` em um perfil de QA isolado conforme descrito acima. Os arquivos `charge.png`, `beam.png`, `impact.png` e as variantes `_low` ficam em `user://`, fora do versionamento. Celulares e tablets físicos ainda não foram testados.

Na cópia limpa, as 776 verificações anteriores e as 30 do Overload totalizaram 806 aprovações, sem falhas. O aviso do repositório de certificados do Windows permaneceu restrito à execução headless.
