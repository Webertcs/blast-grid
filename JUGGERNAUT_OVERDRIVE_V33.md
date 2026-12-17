# BLAST GRID V3.3 — Juggernaut Overdrive

## Auditoria e recuperação em 17/12/2026

Branch `desenvolvimento-fase-02`, HEAD `750e06d`. Antes das edições havia 12 arquivos rastreados modificados (+101/−21), nada preparado para commit e arquivos novos locais, incluindo os sistemas do Cargo Bay, modelos, testes e scripts da V3.3. O diff de arquivos rastreados sozinho não representa a implementação. A retomada preservou esses arquivos e as mudanças locais de `project.godot` (SHA-256 `6879CC9A9FAA34BBE020105DB751415C57A863594A07EAB15FAD2DB8B65F3093`).

## Trabalho já presente

- `juggernaut.gd` mantém 16 de blindagem. Os estágios 16–11, 10–6 e 5–1 têm intervalos após recuperação de 1,95 / 1,50 / 1,10 s. A recuperação dura 1,25 / 1,40 / 1,95 s. O superaquecimento final permite dano dobrado. Distância, alinhamento, saída lateral, bombas e recargas orientam a escolha entre rifle, Ground Shock, Berserker Charge e Magnetic Pulse. Overdrive marca a fase final.
- Em `bomb_tactics.gd`, a combinação anterior de percepção baixa, reação lenta e recarga em decisão frustrada reduzia os chutes. O perfil atual avalia a cada 0,14 s, percebe com 72% de chance e reage em 0,22–0,40 s. O chute sinalizado depende de proximidade, tempo do pavio e caminho livre. Preserva o pavio e admite erro.
- `juggernaut_rifle.gd` trava a direção do Hellfire, avisa por 1,30 s e sustenta as chamas por 1,80 s, com recarga de 8 s. A frente destrói caixas, aciona bombas e tenta causar dano uma vez por personagem até o limite sólido. Plasma Burst lança três projéteis a intervalos de 0,29 s. A apresentação inclui áudio, calor, luz, partículas e recuo. A presença visual do chefe vem das poses e efeitos, mantendo a colisão. O material dos Stalkers realça o contraste.
- `stalker_pack.gd` convoca dois Stalkers uma vez no estágio final, revalida os locais e impede a extração durante a chegada e enquanto houver sobreviventes.

## Alterações desta retomada

O Plasma Burst exibia só a linha central. As duas trajetórias laterais agora usam os mesmos ângulos dos disparos e cada aviso termina no primeiro obstáculo detectado. O teste de ocupação por bomba agora afasta ASH antes de avaliar a vaga. Foram acrescentadas quatro verificações de aviso e colisão, o cenário `tests/overdrive_field.gd` e a captura da preparação do Plasma Burst.

O Gridstalker foi registrado separadamente em `THIRD_PARTY_ASSETS.md`. O Gridstalker e o Hexapod continuam reservados, sem referências em cenas, scripts ou testes. Nenhum asset original removido, dependência instalada, Setor 04 criado ou operação de publicação realizada.

## Resultados

Godot 4.7.2 a 60 Hz com dados isolados sob `.godot/qa`. As execuções headless registraram um erro de leitura do armazenamento de certificados do ambiente. As suítes concluíram sem falha de asserção.

| Suíte | Verificações aprovadas |
| --- | ---: |
| verify | 99 |
| tutorial_and_armor | 56 |
| navigation, 10.800 quadros por semente (42, 81, 456, 789) | 172 |
| cargo | 50 |
| enemy32 | 90 |
| overdrive | 71 |
| Total | 538 |

O ensaio controlado de chutes produziu 16 oportunidades, 12 avisos e 12 chutes em 20 aproximações. No ensaio de campo, com posições iniciais fixas, dano normal e comandos de toque simulados, houve quatro oportunidades e dois chutes em oito aproximações. Em outro corredor, ASH saiu lateralmente durante o aviso do Hellfire e conservou as três vidas. A IA escolheu os ataques.

Em `overdrive_sim.gd`, oito duelos isolados com ASH invulnerável, capacidade de três bombas e alcance quatro permitiram observar todos os estágios. Foram 272 bombas, 13 oportunidades, 11 avisos e 10 chutes efetivos, 41 Ground Shocks, 7 Hellfires, 11 rajadas (33 projéteis), 5 cargas, 2 pulsos e 8 Overdrives. Cada duelo teve dois reforços e uma extração após as três eliminações. Com `--vulnerable`, o controlador perdeu os oito duelos em 12,3–19,6 s. Houve um chute, três Hellfires, três rajadas e cinco Ground Shocks. O bot persegue alvos e planta bombas com pouca capacidade de evasão. Esses resultados não estabelecem a dificuldade para jogadores humanos.

## Homologação

O desenvolvedor aprovou a V3.3 após concluir manualmente o Setor 03 em 03:45, com 15.120 pontos, três estrelas, 15 robôs destruídos e três vidas restantes. O material local de homologação inclui dez capturas e um vídeo dirigido em `.godot/qa/v33_final/`, fora do Git. O desempenho em dispositivos móveis continua sem medição.

## Recuperação em cópia limpa

Na raiz do projeto, com Godot 4.7.2, execute `godot --headless --import`. O importador extrai as texturas dos GLBs de Stalker e Juggernaut Armed. Os quatro recursos otimizados normais e reduzidos estão incluídos para execução imediata após a importação. Para recriá-los, execute `godot --headless --script res://tools/bake_enemy32.gd`. A reconstrução reproduziu os quatro SHA-256. Os modelos reservados não são necessários.
