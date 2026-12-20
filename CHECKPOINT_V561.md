# BLAST GRID V5.6.1 — Reactor Core Complete

Checkpoint homologado do Sector 05. A homologação manual confirmou a distribuição da ARC-X, o visual do VITAL CORE e a recuperação de uma para três vidas.

## Conteúdo e verificação

- [Reactor Core e integração do ARCFLUX](REACTOR_CORE_V50.md)
- [Reactor Fury e instalação dos sons](REACTOR_FURY_V54.md)
- [Animações, controles e regressão dos cinco setores](ARMED_READY_V56.md)
- [Correção da ARC-X e validação de 80 tentativas](RANDOM_LOOT_V561.md)

Para inspecionar o VITAL CORE, abra `scenes/debug/vital_core_preview.tscn` e use F6 no editor. D ou seta direita coleta o item. R reinicia a prévia. Habilite os efeitos sonoros para ouvir a coleta. A cena é restrita à depuração e não modifica as chances das missões.

## Avisos técnicos

- O Godot 4.7.2 registrou em algumas execuções um UID inválido da textura `arc_x_rifle_2.png`. O carregamento pelo caminho funcionou. Se o aviso reaparecer em uma cópia limpa, confira a importação da textura e do GLB antes de exportar.
- Algumas execuções automatizadas reportaram instâncias de ObjectDB e recursos ainda em uso ao encerrar. Os testes funcionais passaram. Verificar retenção de memória em sessões longas e ciclos de replay antes da publicação.
- O Jolt apontou saturação de tarefas durante testes simultâneos. A repetição isolada da navegação concluiu 43 verificações sem reproduzir o aviso. Os testes de áudio precisam rodar em tempo real para manter o relógio e a reprodução sincronizados.
- O ambiente restrito do Windows emitiu avisos de acesso a certificados e ao cache do editor. As capturas e os logs locais em `.godot/qa/` não acompanham o repositório.
- A avaliação em dispositivo móvel físico continua pendente. O rig usa IK nos pulsos e não articula os dedos individualmente.
- ARCFLUX e o banco de sons licenciados ficam fora do Git. Uma cópia sem os pacotes usa efeitos alternativos. A proteção contra extração exigida pela Shapeforms na distribuição comercial continua pendente. Consulte o guia de áudio antes de exportar.

O checkpoint não requer migração de `user://blast_grid.cfg`. A distribuição temporária das recompensas não faz parte do salvamento.
