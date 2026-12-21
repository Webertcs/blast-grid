# BLAST GRID V6.2 — Cinematic Experience

Base local 2c1ccac. Validação em Windows, Godot 4.7.2, D3D12 Mobile, RTX 3060 Ti. Alterações locais sem commit.

## Prévia e campanha

Abrir `res://scenes/cinematics/cryo_arrival.tscn` e pressionar F6. Ao terminar ou pular, a prévia encerra. Na campanha, NEXT MISSION sinaliza a origem da transição. Só esse fluxo grava seen_reactor_cryo após aceitar a troca para Cryogenic Vault. Pular também conta como visualização. A sequência instancia modelos sem lógica de jogador, inventário, combate ou HUD.

A abertura usa a malha otimizada do Hexapod em pose estática de destroço. ASH usa Idle e walking_2_inplace. A câmara industrial é montada por código com tanques do Vault. O núcleo usa luz animada. A névoa usa fog e planos translúcidos. No modo reduzido há menos partículas, malha simplificada e luz principal sem sombra dinâmica. Amostras comerciais continuam locais, com alternativas do banco do projeto.

## Capturas no Godot

[2 s](shot2.png) · [6 s](shot6.png) · [10 s](shot10.png) · [14 s](shot14.png)

Revisão visual dos quatro planos e das transições por amostragem. Execução gráfica adicional em tempo real sem erros no log e sem criação de blast_grid.cfg.

## Verificações

Usar APPDATA e LOCALAPPDATA apontando para uma nova pasta em .godot/qa por execução. Para reactor50 usar uma subpasta de .godot/qa/reactor50. Nunca executar os testes de campanha no perfil normal.

- `--resolution 1280x720 --fixed-fps 24 --script tests/arrival62.gd` gera imagens em .godot/qa. Verificado perfil sem salvamento.
- `--headless --fixed-fps 60 --script tests/campaign62.gd` aciona finish_level() no Reactor real, pressiona NEXT MISSION duas vezes e verifica destino, persistência, repetição, botão, ESC, toque injetado e fallback com cena vazia. Seis PASS com e sem áudio local. O teste força a vitória e não joga o combate. O fallback cobre falha de entrada e ausência de confirmação da inicialização. Não recupera travamento do motor.
- navigation, cargo e biogenesis tiveram 43, 50 e 92 verificações respectivamente, zero falhas. reactor50 registrou REACTOR OK. vault61, vault_walk61 e vault_campaign61 passaram nos testes de estabilidade, travessia, combate, extração, gravação, replay e menu.

## Pendências

As execuções headless aceleradas da prévia e dos testes Vault registraram instâncias e recursos em uso ao sair. O log detalhado da prévia inclui AudioStreamWAV. A última execução gráfica em tempo real e a campanha V6.2 terminaram sem esses avisos. A causa exata segue em aberto.

Faltam homologação em celular físico, avaliação auditiva do mix, revisão contínua do contato dos pés e partida humana completa. A caminhada usa velocidade constante sem correção por cinemática inversa. A prévia foi executada diretamente pelo Godot, sem automação do teclado no editor.
