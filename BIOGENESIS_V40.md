# BLAST GRID V4.0 — BIOGENESIS

Implementação local em `desenvolvimento-fase-02`, baseada em `41f1c5dd9443fd1e210fc8aa9775005a7ca1b933`. O estado atual está disponível para homologação. Não houve commit, push ou merge.

## Entrada e progressão

Selecione o Setor 04 após vencer Cargo Bay ou use NEXT MISSION na vitória do Setor 03. O identificador de save é `bio`. Pontuação, tempo mínimo, estrelas e estatísticas usam GameProgress sem migração. O bônus de tempo e a terceira estrela usam 420 s e a regra existente de três vidas. A missão continua após esse tempo. ASH mantém teclado, toque, NITRO e poderes.

## Arquitetura e inventário

| Módulo novo | Responsabilidade |
| --- | --- |
| `scenes/levels/biogenesis_04.tscn`, `scripts/levels/biogenesis_04.gd` | Cena, FACILITY e objetos dinâmicos |
| `scripts/environment/bio_art.gd` | Piso, laboratórios, contenção, danos, vegetação, iluminação e perímetro |
| `scripts/components/bio_audio.gd` | Duas trilhas sintetizadas a 16 kHz, com pulsação, alarme e percussão metálica |
| `scripts/systems/bio_session.gd` | Controle de perigos, pontuação, áudio, surgimento do chefe e encerramento |
| `scripts/systems/bio_tactics.gd` | Perfis de percepção, memória, movimentação em grupo e fuga |
| `scripts/enemies/gridstalker.gd` | Seleção de habilidades, áreas de dano, estados, clones e HUD |
| `scripts/enemies/predator_rig.gd`, `predator.gdshader` | Poses, articulação, camuflagem, impacto, hologramas e fúria |
| `tools/bake_gridstalker.gd` | Pesos personalizados sobre o conversor de malha da V3.2 |
| `tests/biogenesis.gd`, `bio_sim.gd`, `bio_capture.gd` | Verificação funcional, simulação e material de homologação |

Foram adaptados `scripts/levels/cargo_level_03.gd` para receber mapa, arte e sessão, `scripts/enemies/meshy_rig.gd` para especializar o caminho da malha e `scripts/systems/bomb_system.gd` para a mensagem de extração e o dano explícito do chefe. Os mapas anteriores foram mantidos. Em `scripts/components` mudaram `game_progress.gd` e `game_presentation.gd`. Em `scripts/ui` mudaram `blast_menu.gd`, `cargo_alert.gd`, `mission_result.gd` e `pause_menu.gd`. Atualizados `.gitignore` e `THIRD_PARTY_ASSETS.md`. Os testes aprovados da V3.3 ficaram intactos.

O ambiente reaproveita a biblioteca local Quaternius em `assets/lab23/equipment.res`, a oficina procedural de metal, os efeitos e os inimigos locais. Sem download ou instalação. O Hexapod continua reservado. O inventário agora distingue os arquivos usados pelo Gridstalker dos PNGs extraídos pelo importador.

## Arena e regras

A grade de 15 × 15 usa passo de 1,55 m. São 26 estruturas fixas, 20 caixas e cinco câmaras de ruptura. As câmaras usam a rotina de destruição com recompensa, estilhaços, faíscas, som e atualização da grade. Três portas têm aviso de 1,6 s e fecham por 3,6 s. O fechamento espera personagens, bombas, seus destinos, fogo e pousos reservados. A camada de colisão, a lista de blocos e as rotas são atualizadas na transição. O primeiro teste encontrou duas células isoladas no nordeste. A posição de uma estrutura foi corrigida e todas as combinações das portas voltaram a ser verificadas.

As três áreas de raio 1,31 m têm ciclos de 15 s defasados em 5 s, aviso de 1,7 s e perigo por 2,2 s. Só uma fica ativa por vez. Há uma tentativa de dano por entidade a cada ativação. Inimigos comuns podem morrer por exposição. Gridstalker evita a contaminação e é imune a ela.

Entram 4 Sentinels, 4 Hunters, 3 Titans e 4 Stalkers. A percepção de bombas sobe 8 pontos percentuais e as reações ficam cerca de 15% mais rápidas. Titans e Stalkers preservam o chute. Hunters e Stalkers usam visão bloqueada por obstáculos, memória de 2,8 s e contatos de grupo com validade de 1,6 s. Os demais mantêm a patrulha. As decisões locais usam a grade compartilhada e a recuperação de movimento existente.

## Gridstalker

O GLB original em `assets/enemies/gridstalker/gridstalker.glb` tem 51.500.712 bytes, cabeçalho consistente, 11.757 vértices, 10.000 triângulos, uma malha, um material PBR e três PNGs internos de 4096², 4096² e 2048². Sem skin ou animações de origem. Dimensões locais aproximadas de 1,484 × 1,902 × 1,284 m, eixo vertical Y e frente +Z. A escala visual é 1,08 e o raio físico é 0,48. Foram usados 11 ossos, até duas influências por vértice e poses procedurais com passada, flexão, giro de tronco, movimento das garras, aterrissagem, recuo e queda. Não há clipes de animação externos.

| Arquivo | Bytes | SHA-256 |
| --- | ---: | --- |
| gridstalker.glb | 51.500.712 | `E9B125B10F735DDDC3BD219A9664A42BD555F82DAF65A3627FF5DB6DDD09B340` |
| gridstalker_rig32.res | 6.069.920 | `00FB8645809B1160AD3876686D2D5542BBEB13850F29B6DFE06C663C60B6FE52` |
| gridstalker_rig32_low.res | 1.959.557 | `6617969E5186018BC3710C0A5BF9AB04BA3581B84A1F46399CE7B134161FF5CF` |

Na raiz, use Godot 4.7.2 com `--headless --script res://tools/bake_gridstalker.gd`. O sufixo rig32 identifica o formato compartilhado. A reconstrução independente a partir do GLB reproduziu os dois hashes. Os mapas normais usam até 1024² e os reduzidos até 512². A geometria é compartilhada em cada qualidade. Clones reduzem a frequência da pose e dispensam sombras. Na preparação da V4.3, o desenvolvedor confirmou a geração do Gridstalker no plano pago do Meshy.

### Combate

O chefe entra após os 15 inimigos. The Hunter usa 22–15 pontos, The Phantom usa 14–8 e The Nightmare usa 7–1. Velocidades de 2,08 / 2,50 / 3,05 m/s. Recargas, alcance e avisos estão nas constantes de `gridstalker.gd`. O seletor combina distância, linha de visão, obstáculos, recargas, ações recentes e decisões probabilísticas. Portas e perigos também participam da escolha de rotas e pousos.

| Habilidade | Aviso | Comportamento |
| --- | ---: | --- |
| Energy Claws | 0,83 s | Até três golpes, raio de 1,92 a 2,80 m, bloqueio por cobertura e onda expansiva |
| Phantom Dash | 1,12 s | Direção cardinal travada, até 8 m, interrompida no primeiro impacto, rompe caixas e câmaras |
| Shadow Cloak | 0,69 s | Silhueta rastreável até 2,65 s, vulnerável às bombas, reaparecimento avisado por 0,76 s |
| Predator Leap | 1,24 s | Pouso fixado e revalidado, voo de 0,72 s e impacto de raio 2,14 m |
| Phantom Legion | 0,92 s | Até dois ecos por 7 s, sem dano ou pontos, dissipados pelo fogo |
| Berserk Mode | 1,64 s | Uma ativação, brilho vermelho, combinações e exaustão com dano dobrado |

A recuperação base dura 1,10 / 1,25 / 1,48 s. A exaustão acrescenta 0,62 s. A colisão por mera proximidade do chefe não tira vidas. O dano vem das ações sinalizadas. Clones ficam fora da lista de objetivos e são descartados na derrota do chefe ou de ASH.

## Verificação

Godot 4.7.2, física a 60 Hz, perfis temporários sob `.godot/qa/biogenesis40/`. As execuções headless registraram falha de leitura do repositório de certificados do Windows. Não houve erro de script nas execuções finais.

| Suíte | Aprovadas |
| --- | ---: |
| verify | 99 |
| tutorial_and_armor | 56 |
| navigation, 10.800 quadros por semente, 42 / 81 / 456 / 789 | 172 |
| cargo | 50 |
| enemy32 | 90 |
| overdrive | 71 |
| biogenesis | 88 |
| Total | 626 |

A suíte nova verificou menu bloqueado e liberado, abertura pelo botão, melhor resultado, replay, preservação de save, oito combinações das portas, passagem de explosões, ocupação e reserva de bombas, contaminação, cápsula, distribuição, ataques, dano, fases, clones, derrota, vitória, pausa, reinício e rig reduzido. O teste de entrada injetou a tecla física de espaço e exercitou os métodos de joystick, bomba e NITRO da interface tátil. Não houve teste manual do teclado ou de tela sensível ao toque.

Para repetir no Windows, defina APPDATA e LOCALAPPDATA em uma nova subpasta de `.godot/qa/biogenesis40/` apenas no processo de teste. Use `--headless --fixed-fps 60 --script res://tests/biogenesis.gd`. Para as simulações, substitua o script por `res://tests/bio_sim.gd` e acrescente `-- run`, `-- run more` ou `-- duel`. Cada lote deve usar um perfil separado.

### Simulação autônoma com dano normal

Os lotes finais `7b929*` e `a8c7*` começaram no spawn normal com o equipamento inicial. O controlador envia direção, corrida e pedidos de bomba. A IA decide todos os ataques. As sementes 42 e 137 terminaram a missão em 186,65 e 207,28 s, com 16 eliminações e uma vida restante em ambas. As sementes 81, 456, 789, 231, 321, 882, 18, 53, 260 e 12 terminaram em derrota antes do chefe. Um ensaio anterior deixou o bot parado após as eliminações. O controlador de teste passou a seguir os centros das células até a extração. Não se alterou a condição de vitória do jogo.

O lote adicional `074b*` removeu apenas os inimigos iniciais para medir o chefe com um bot sem corrida e dano normal. Quatro derrotas com 8, 10, 5 e 6 pontos de blindagem restantes. A contagem abaixo mede inícios de habilidade, com uma entrada por sequência de garras.

| Habilidade | 12 partidas desde o início | 4 duelos isolados |
| --- | ---: | ---: |
| Energy Claws | 5 | 10 |
| Phantom Dash | 18 | 26 |
| Predator Leap | 5 | 8 |
| Shadow Cloak | 6 | 2 |
| Phantom Legion | 4 | 5 |
| Berserk Mode | 2 | 2 |

As duas vitórias ficaram abaixo da meta de 5 a 8 minutos. O bot conhece a grade e as ameaças e tem comportamento repetitivo. Estes resultados não estimam a taxa de vitória humana. Prioridades de homologação são sobrevivência inicial, frequência das investidas, janelas de contra-ataque e tempo de conclusão. As sementes não garantem replays idênticos entre execuções.

## Renderização e mídia

Godot 4.7.2 com Forward Mobile, D3D12 e GeForce RTX 3060 Ti. Amostras pontuais das capturas, com contadores globais de renderização. Resoluções diferentes limitam a comparação direta.

| Cena | Janela | Chamadas | Primitivas | Memória de vídeo reportada |
| --- | --- | ---: | ---: | ---: |
| Entrada normal | 1366 × 768 | 143 | 790.963 | 295 MiB |
| Panorâmica normal | 1366 × 768 | 211 | 1.251.793 | 295 MiB |
| Chefe em jogo | 1366 × 768 | 145 | 700.673 | 253 MiB |
| Entrada reduzida | 1024 × 768 | 128 | 383.390 | 244 MiB |
| Panorâmica reduzida | 1024 × 768 | 202 | 554.027 | 244 MiB |

Quatro luzes locais sem sombra no modo normal. O modo reduzido remove essas luzes, vapor e faíscas ambientais, diminui a vegetação, desliga sombras da luz principal e reduz a frequência da pose. Os avisos continuam disponíveis. Não foram medidos FPS sustentados, consumo térmico ou desempenho em smartphone, tablet e exportações.

Os arquivos de QA são locais e ignorados pelo Git. A câmera e as habilidades do vídeo foram dirigidas pelo roteiro `tests/bio_capture.gd`. A gravação tem áudio, 1.454 quadros, 1152 × 648 e 60 quadros/s codificados. A taxa do arquivo não mede a velocidade real do jogo.

- [Vídeo MP4](.godot/qa/biogenesis40/biogenesis.mp4) e [pasta de QA](.godot/qa/biogenesis40/)
- [Arena](.godot/qa/biogenesis40/overview.png), [entrada](.godot/qa/biogenesis40/play.png), [cápsulas](.godot/qa/biogenesis40/capsules.png), [portas e contaminação](.godot/qa/biogenesis40/gates_toxin.png)
- [Modelo](.godot/qa/biogenesis40/gridstalker.png), [chefe em jogo](.godot/qa/biogenesis40/boss_gameplay.png), [modo reduzido](.godot/qa/biogenesis40/low.png)
- [Garras](.godot/qa/biogenesis40/energy_claws.png), [investida](.godot/qa/biogenesis40/phantom_dash.png), [salto](.godot/qa/biogenesis40/predator_leap.png), [camuflagem](.godot/qa/biogenesis40/shadow_cloak.png), [clones](.godot/qa/biogenesis40/phantom_legion.png), [fúria](.godot/qa/biogenesis40/berserk_mode.png), [fase final](.godot/qa/biogenesis40/nightmare.png)

## Retomada

O diretório `.godot/qa/biogenesis40/checkpoint_local/` contém uma cópia dos arquivos da V4.0 com caminhos relativos à raiz, incluindo o modelo e os derivados. É um complemento da base 41f1c5d. O diretório .godot pode ser descartado pelo editor, portanto a árvore de trabalho é a fonte primária até o versionamento. A alteração preexistente de `project.godot` foi preservada fora dessa cópia. SHA-256 local `6879CC9A9FAA34BBE020105DB751415C57A863594A07EAB15FAD2DB8B65F3093`.
