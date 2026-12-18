# BLAST GRID — V4.2 Predator Refinement

Validação local de 18/12/2026 no Godot 4.7.2, branch `desenvolvimento-fase-02`, base `41f1c5d`. Os hashes dos assets, das cenas, do rig e de `project.godot` conferem com o manifesto externo V41.csv.

## Alterações

- O Setor 04 usa `heavy_battle_.ogg` do laboratório e `boss.wav` no confronto inteiro. A entrada mantém a transição gradual. Berserk preserva a posição da música. O banco de efeitos V4.1 e os níveis das explosões permanecem iguais.
- A armadura escreve profundidade opaca com contorno moderado e detalhes vermelhos. Só a camuflagem e os hologramas descartam fragmentos. [Combate](.godot/qa/biogenesis42/boss_gameplay.png) · [Detalhe](.godot/qa/biogenesis42/gridstalker.png) · [Shadow Cloak](.godot/qa/biogenesis42/shadow_cloak.png).
- Na V4.1 a primeira fase dependia de curta distância ou alinhamento para investida. Até as garras exigiam a largura livre de uma corrida. O temporizador de observação também reiniciava durante perseguições sem opções. A preparação já era um estado separado.
- Agora as garras têm prioridade dentro do alcance com visão central livre. A investida mantém a verificação de largura. O salto pode transpor cobertura desde a primeira fase. A camuflagem aproxima o chefe por até 2,15 s. Legion exige espaço e ausência de clones ativos, com recarga de 9,5 s. Na primeira fase também exige aproximação prolongada.
- Ao iniciar o aviso, o chefe zera a velocidade e encerra o flanco. Após a recuperação pode observar, reposicionar-se ou encadear ataques com aviso completo. Berserk permite salto seguido de camuflagem ou garras. Permanecem 22 pontos, velocidades, dano, colisões, avisos e inimigos comuns.

## Duelos com dano normal

Oito duelos por versão, sementes 42, 81, 456 e 789 em dois perfis de ASH. O simulador remove a primeira onda e dispara a entrada normal do chefe. Sem proteção, ordens de ataque ou alteração de recargas. Cada ativação conta uma preparação, mesmo em caso de cancelamento. Golpes adicionais de um combo não contam como novas ativações.

| Habilidade | V4.1 | V4.2 |
| --- | ---: | ---: |
| Energy Claws | 25 | 16 |
| Phantom Dash | 15 | 15 |
| Predator Leap | 12 | 31 |
| Shadow Cloak | 18 | 31 |
| Phantom Legion | 11 | 13 |
| Berserk Mode | 4 | 3 |
| Total | 85 | 109 |
| Ativações por minuto | 10,1 | 12,9 |

| Estado | V4.1 | V4.2 | Segundos V4.2 |
| --- | ---: | ---: | ---: |
| Observação ou espera parado | 9,8% | 10,3% | 52,1 |
| Perseguição | 34,4% | 16,8% | 85,2 |
| Preparação e revelação | 19,4% | 26,1% | 131,9 |
| Execução de habilidade | 13,1% | 19,7% | 99,5 |
| Recuperação | 19,7% | 24,4% | 123,6 |
| Flanco | 3,6% | 2,7% | 13,6 |

Tempo total observado de 504,0 s e 505,9 s a 60 Hz. Execução inclui deslocamento camuflado. O maior intervalo contínuo em caça, incluindo observação e flanco, caiu de 15,6 para 7,0 s. ASH concluiu 1/8 e 2/8 duelos, respectivamente. A amostra não determina a dificuldade humana. As garras tiveram menos ativações totais apesar da prioridade de perto. Nas quatro partidas completas adicionais da V4.2, o bot morreu antes do chefe.

## Verificação

707 verificações aprovadas, zero falhas. Verify 99, tutorial_and_armor 56, navigation 172 (quatro sementes de 10.800 quadros), cargo 50, enemy32 90, overdrive 71, biogenesis 88, cinematic41 66 e predator42 15. O teste cinematográfico foi adaptado para comparar os recursos aprovados e o loop OGG. A nova suíte verifica também reprodução do efeito blast no canal SFX, cobertura, trava de preparação, recargas e combos.

Captura interna com áudio Dummy de −22,4 dB RMS na arena, −15,9 dB no chefe e −14,7 dB em Nightmare. O aviso de certificados do Windows persistiu em modo headless. O ajuste final de cor foi conferido em execução gráfica após a bateria automatizada.

Logs locais em `.godot/qa/before42/` e `.godot/qa/v42final/`. Para repetir os duelos, execute `--headless --fixed-fps 60 --script res://tests/bio_sim.gd -- duel` e depois `-- duel run`, com APPDATA e LOCALAPPDATA em perfis separados sob `.godot/qa/`.

## Homologação

Abra `scenes/levels/biogenesis_04.tscn` no Godot e pressione F6. Confira a leitura da armadura sobre contaminação, a frequência de garras a curta distância, os avisos de salto e a continuidade da música durante Berserk. Avalie a mistura das explosões com as trilhas em alto-falantes ou fones.
