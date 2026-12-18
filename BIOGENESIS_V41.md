# Blast Grid V4.1 — Proteção e validação

Em 18/12/2026, o Godot 4.7.2 executou 692 verificações com zero falhas em 11 processos, todos com saída 0. A árvore local da branch `desenvolvimento-fase-02` tem como base `41f1c5dd9443fd1e210fc8aa9775005a7ca1b933`. A validação preservou a dificuldade e a apresentação.

## Resultados

| Suíte | Aprovadas | Falhas |
| --- | ---: | ---: |
| verify | 99 | 0 |
| tutorial_and_armor | 56 | 0 |
| navigation, sementes 42, 81, 456 e 789 | 172 | 0 |
| cargo | 50 | 0 |
| enemy32 | 90 | 0 |
| overdrive | 71 | 0 |
| biogenesis | 88 | 0 |
| Subtotal anterior | 626 | 0 |
| cinematic41 | 66 | 0 |
| **Total** | **692** | **0** |

Cada execução usou APPDATA e LOCALAPPDATA próprios em `.godot/qa/validacao41-20261218-100036/<execução>/`, com saída em log.txt. As sete suítes anteriores usaram `--headless --fixed-fps 60 --script res://tests/<suíte>.gd`. A navegação recebeu `-- 10800 <semente>` em quatro execuções de 43 verificações cada. A suíte cinematic41 usou `--headless --audio-driver Dummy --script res://tests/cinematic41.gd` em tempo real.

Os 11 logs registraram `Failed to read the root certificate store` no Windows. Não houve erros de script. A captura interna confirmou sinal nas três trilhas. A qualidade nos alto-falantes, a legibilidade dos avisos em movimento e a dificuldade continuam sujeitas à homologação manual.

## Cópias e recuperação

Diretório externo em `D:\DESENVOLVIMENTO\BACKUPS\blast-grid\V41-20261218-100036`. Cada conjunto tem um CSV na raiz com caminho relativo, tamanho e SHA-256. A comparação com a origem foi repetida sem divergências.

| Pasta | Arquivos | Bytes | Conteúdo |
| --- | ---: | ---: | --- |
| V41 | 1.560 | 705.707.132 | Árvore anterior aos testes, incluindo assets ignorados, sem .git e .godot |
| V40 | 29 | 59.711.737 | Complemento original checkpoint_local da V4.0 |
| PCM | 25 | 6.305.844 | Áudio intermediário para regeneração |

O SHA-256 de project.godot é `6879CC9A9FAA34BBE020105DB751415C57A863594A07EAB15FAD2DB8B65F3093`. O relatório e os logs ficam separados da cópia pré-teste.

Para restaurar a V4.1, copie V41 para uma pasta vazia, confira os hashes contra V41.csv e importe project.godot no Godot 4.7.2 para recriar o cache. Para regenerar o áudio, copie o conteúdo de PCM para `.godot/qa/biogenesis41/pcm/` nessa restauração.

Para recuperar a V4.0, use uma cópia separada da base Git indicada acima e sobreponha os arquivos de V40 mantendo os caminhos. O checkpoint não contém project.godot. Copie esse arquivo de V41 para manter a configuração local. A integridade foi verificada por hash. Não foi executada uma restauração completa.

## Homologação manual

Abra `res://scenes/levels/biogenesis_04.tscn` diretamente no Godot para jogar o Setor 04. Confira portas, contaminação, transições musicais, pausa, avisos dos ataques e as três fases do Gridstalker.
