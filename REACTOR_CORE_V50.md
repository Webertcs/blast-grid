# Blast Grid V5.0 — Sector 05 / Reactor Core

19/12/2026 · Arena para homologação artística e funcional · Base 4493802

Abra [reactor_core_05.tscn](scenes/levels/reactor_core_05.tscn) no Godot e pressione F6. A geometria e os atores são montados em execução. O menu principal permanece como estava.

## Comparação artística

| Referência principal | Arena em execução |
|---|---|
| ![Referência](assets/environments/reactor_core/reactor_arena_reference.png) | ![Arena](.godot/qa/reactor50/arena.png) |

O núcleo azul ocupa o eixo superior. A entrada fica a sudoeste e a extração a nordeste. A iluminação alterna azul e âmbar entre as tubulações e os postes. O piso usa reactor_floor.png diretamente. O GLB do piso não participa da cena.

A grade quadrada ocupa menos largura que a composição panorâmica da referência. A turbina da direita foi girada para criar um corredor vertical. As paredes têm menos detalhes que a ilustração e a sinalização das descargas é mais contrastante. As 16 unidades deixam a arena mais povoada. A vista completa usa câmera de inspeção sem HUD. Na câmera de jogo, o núcleo sai parcialmente ou completamente do quadro perto do ponto de partida.

![Câmera de jogo](.godot/qa/reactor50/gameplay.png)

[4:3](.godot/qa/reactor50/4x3.png) · [21:9](.godot/qa/reactor50/wide.png) · [16:9](.godot/qa/reactor50/gameplay.png)

As capturas são locais e ficam no cache ignorado pelo Git. O teste coloca uma bomba, desloca ASH uma célula, oculta a mensagem de introdução e adianta a fase dos perigos para mostrar os efeitos.

## Implementação

- Grade assimétrica de 17 × 17 com colisores retangulares ajustados à ocupação dos equipamentos. A câmera ortográfica segue ASH com limites por proporção de tela. O núcleo fica translúcido quando ASH, uma bomba ou um inimigo passa atrás dele.
- 10 Sentinels e 6 Hunters. Eliminar os 16 libera a extração sem chefe. O Hexapod é apenas uma carcaça estática além da parede norte.
- 28 caixas, cinco com faixas azuis. Ao explodirem, essas cinco eletrificam a célula e as vizinhas ortogonais livres de máquinas. Turbinas liberam vapor a cada 6,4 s e transformadores descarregam a cada 5,6 s. O contorno âmbar pisca por 1,25 s antes dos 0,85 s de perigo para ASH.
- Seis malhas em duas qualidades existentes, sem reconversão. Música factory.ogg, bombas, explosões, pontuação e proteção contra dano reutilizadas.
- Navegação compartilhada consulta a região do AStar. Bombas continuam com a região anterior por padrão. Só esta fase define 17 × 17. Pausa e resultado reconhecem reactor. Sem mudanças nas cenas anteriores ou na alteração preexistente de project.godot.

## Verificação essencial

Godot 4.7.2, Windows, D3D12 Forward Mobile. [Teste](tests/reactor50.gd) com perfil isolado em .godot/qa/reactor50. O teste grava configurações somente nesse perfil. Usar --script res://tests/reactor50.gd com --fixed-fps 60 e --resolution 1440x810 para capturas ou --headless para qualidade reduzida.

As duas execuções registraram REACTOR OK. Foram verificados os 16 inimigos, a bomba no limite externo, caminhos da entrada para todas as células livres, os estados de aviso e ativação de vapor e arcos, a destruição de caixa com pontuação e o dano após o aviso. Inspeção visual a 1440 × 810, 1024 × 768 e 1680 × 720.

O teste gráfico terminou sem erros. O teste headless manteve o erro de leitura do repositório de certificados do Windows. O áudio simulado deixava recursos abertos ao encerrar e foi desligado no teste headless. Música e efeitos permaneceram habilitados na execução gráfica.

Ainda dependem de homologação a leitura em movimento, o equilíbrio dos perigos e a partida completa até a saída. Sem regressão completa, teste em dispositivo móvel, vídeo, combate do Hexapod ou avanço para outro setor.

## V5.1 — Hexapod Overload

Primeira etapa implementada. A malha dinâmica de alta tensão substitui os braços simétricos. Trajetórias, ramificações e faíscas usam gerador aleatório próprio. A qualidade reduzida diminui a frequência e a quantidade de segmentos e dispensa a luz móvel. Mantidos mapa, câmera, avisos e intervalos ambientais. A campanha passa a oferecer Reactor Core após a vitória em Biogenesis.

Segunda etapa implementada. A cena scenes/levels/hexapod_duel.tscn abre o duelo por F6 sem gravar vitória. O chefe usa 30 pontos de blindagem, dois trios de patas alternados, escudo independente e uma única convocação de três Hunters. A sessão reaproveita a varredura do Laser Strike, os chutes e a pontuação. A primeira verificação dirigida mediu 23,845 m de plasma, duas bombas enfileiradas e três caixas destruídas. O carregamento antecipado do menu no teste falhou antes da inicialização do autoload DisplayMode e foi transferido para depois da inicialização.

### Entrega para homologação manual

- Campanha pelo menu após Biogenesis ou F6 em [Reactor Core](scenes/levels/reactor_core_05.tscn). O mapa, a câmera, a distribuição e o comportamento dos 16 inimigos iniciais continuam iguais. A carcaça decorativa foi retirada para usar o Hexapod como chefe.
- F6 em [Hexapod Duel](scenes/levels/hexapod_duel.tscn) inicia diretamente no Guardian com a arena intacta e equipamento inicial. A vitória de treino não é salva. A campanha usa a pontuação existente com alvo de 420 s para o bônus.
- Guardian de 30 a 21, Overload de 20 a 11 e Meltdown de 10 a 1. Cada explosão distinta tira um ponto durante a vulnerabilidade. Escudo de 2,45 s com ciclo independente de 11, 10 e 9 s. O painel mostra blindagem, estágio, proteção e ação.
- O plasma usa as três linhas de colisão do Laser Strike e atravessa caixas. Tesla e minas escolhem células alcançáveis perto de ASH. As minas armam após 1,25 s e expiram aos 7 s. O impacto das patas alcança 3,45 m e respeita obstáculos indestrutíveis. Na fase final, ataques combinados, arcos, faíscas, som e redução progressiva dos intervalos acompanham os três reforços. Os drones perseguem ASH mesmo fora da distância usual do Hunter.
- Os sistemas compartilhados usam agora o limite da região para plasma e chutes. O esqueleto compartilhado permite nomes próprios dos ossos. As fases anteriores mantêm a região padrão e seus esqueletos originais.

### Evidências de 19/12/2026

[Teste dirigido](tests/hexapod51.gd) em perfil isolado .godot/qa/reactor51, Godot 4.7.2. Usar --script res://tests/hexapod51.gd --fixed-fps 60 --resolution 1440x810 ou --headless para os recursos reduzidos. O teste altera o perfil isolado e usa posições, tempos, blindagem e vidas controlados. As imagens mostram situações dirigidas.

| Verificação | Observação |
|---|---|
| Plasma | 23,845 m, dano a ASH, duas bombas diretamente atingidas e uma terceira fora do feixe detonada por reação em cadeia. Um segundo tiro destruiu três caixas. A turbina bloqueou o feixe a menos de 1 m. |
| Chute | Uma bomba real foi redirecionada e avançou três células. |
| Escudo | Bloqueou o impacto. Após expirar, dois eventos da mesma origem descontaram um ponto no total. |
| Tesla, minas e impacto | Cada ataque reduziu a vida de ASH. O teste da mina confirmou a janela de aviso sem dano. |
| Meltdown e drones | Com 10 pontos, o HUD passou a quatro robôs. Três reforços permaneceram após a morte do chefe. A extração só abriu quando o último foi removido. |
| Rotação | Em 18 s de relógio dirigido, escudo, impacto, plasma, Tesla, minas, escudo, Tesla, impacto e minas. A convocação única e a entrada em Meltdown foram verificadas separadamente. |
| Seis patas | Em qualidade reduzida, 40 passos de teste de 4 cm em linha reta. As seis patas elevaram os apoios. Deriva máxima calculada abaixo de 0,001 m na fase de apoio estabilizada. As transformações dos 12 segmentos permaneceram finitas e sem escala indevida. O teste não mede cada vértice da malha durante curvas. |
| Progressão | A retirada controlada dos 16 inimigos fez surgir o chefe com 30 pontos. Foi exercitada a tela de fases com Biogenesis concluída em perfil isolado. A conclusão do duelo não gravou vitória de campanha. |

O teste gráfico normal terminou com HEXAPOD OK sem erros. A rodada reduzida ampliada também terminou com HEXAPOD OK. O teste essencial reactor50 retornou REACTOR OK. Permanece o erro de certificados do Windows no modo headless. As verificações ampliadas de apoio e conclusão do treino foram executadas em modo reduzido.

[Plasma](.godot/qa/reactor51/plasma.png) · [Tesla](.godot/qa/reactor51/tesla.png) · [Meltdown](.godot/qa/reactor51/meltdown.png) · [Log reduzido](.godot/qa/reactor51/low.log)

Pendentes de homologação manual a percepção de peso e contato nas curvas, o áudio, controles de toque em aparelho físico, dificuldade comparada ao Gridstalker e duração real de 5 a 7 minutos. A regressão de 806 verificações foi reservada para a etapa final.

## V5.2 — Refinamento do Hexapod

Abra [o duelo](scenes/levels/hexapod_duel.tscn) por F6 para começar com 5 bombas e alcance 6. A [campanha](scenes/levels/reactor_core_05.tscn) inicia com 1 bomba, alcance 2 e os 16 adversários originais. O teste conferiu ambos os valores. Mantidos os 30 pontos, os limiares de estágio, o enxame, a sobrecarga, o mapa e a câmera.

### Apresentação e espaço

Escala visual de 1,12 para 1,40 (+25%). O colisor permanece com raio de 0,48 m. Seis sondas recolhem as extremidades junto à geometria sólida. A verificação de movimento do colisor cobriu 353 pares adjacentes livres, uma direção por par. As seis patas levantaram no ciclo e a deriva do apoio nominal em linha reta ficou abaixo de 0,001 m. A medida não inclui a retração junto às paredes. A malha visual ainda precisa de inspeção manual nas curvas apertadas.

[Carregamento e corredor de aviso](.godot/qa/reactor52/charge.png) · [Plasma em execução](.godot/qa/reactor52/plasma.png)

O aviso âmbar dura 1,16 s. O disparo usa dois cilindros com emissão aditiva e filamentos dinâmicos ao longo da distância determinada pela varredura de colisão do Laser Strike. O efeito combina o som de plasma existente com o impacto grave. Os arcos cessam em 0,31 s, o feixe em 0,39 s e o calor em 0,68 s. Até quatro luzes e 16 elementos de fumaça de percurso, com duração máxima de 0,76 s. O impacto usa o efeito existente de até 0,8 s. A variante reduzida preserva o núcleo, a envoltória e um filamento, sem as luzes e a fumaça de percurso.

### Seleção de ataques

O algoritmo anterior dava ao plasma mais prioridade que a Tesla e as minas quando todas estavam disponíveis. Agora há prioridade para o impacto em alcance e sem bloqueio, seguida de Tesla e minas, com bônus para habilidades há mais tempo sem uso. A recarga base do plasma subiu de 5,5 para 8 s. O escudo continua independente e dura 2,45 s. No Guardian a primeira ativação passou de 6 para 8,5 s e o ciclo de 11 para 14 s. O intervalo de perseguição entre ataques diminuiu 0,17 s.

[Teste de frequência](tests/guardian52.gd) em 24 s a 60 Hz por versão, com a IA livre, ASH invulnerável em trajeto programado no corredor e colisões ativas. Sem forçar a seleção. A contagem registra inícios de habilidades. A amostra cobre o Guardian e não representa uma partida inteira.

| Habilidade | Primeira V5.1 | Primeira V5.2 | Total em cada versão |
|---|---|---|---|
| Seismic Stomp | 1,67 s | 1,67 s | 3 |
| Tesla Storm | 8,12 s | 4,67 s | 2 |
| Minefield | 11,28 s | 7,67 s | 2 |
| Energy Shield | 6,02 s | 8,50 s | 2 |
| Plasma Cannon | 4,83 s | 13,67 s | 1 |

[Antes](.godot/qa/reactor52/baseline.log) · [Depois](.godot/qa/reactor52/freq.log)

### Verificações dirigidas

[Teste V5.2](tests/hexapod52.gd) com perfil isolado em .godot/qa/reactor52. O disparo medido alcançou 23,845 m, tirou uma vida, enfileirou duas bombas e provocou uma terceira detonação fora do eixo. Outro tiro destruiu três caixas. O teste contra turbina limitou a distância a menos de 1 m. Com reação após 0,4 s, deslocamento lateral de 0,975 m e invulnerabilidade desativada, ASH evitou o terceiro disparo sem perder vida.

[Execução gráfica](.godot/qa/reactor52/test.log) sem erros e [rodada reduzida com passagens e evasão](.godot/qa/reactor52/low.log) com o erro conhecido de certificados do Windows. Capturas e logs locais ficam no cache ignorado pelo Git. Sem regressão completa. A dificuldade percebida, a mixagem sonora, a leitura em diferentes rotas e o contato das patas durante curvas ficam para homologação manual.

## V5.3 — ARCFLUX Combat Upgrade

### Instalação local e distribuição

ARCFLUX 1.1.0 Full, de gennai. Foram consultados README.md, LICENSE.txt, scripts, shaders, presets e o showcase do projeto completo. A licença comercial acompanha o pacote original. A distribuição de fontes do pacote é restrita. Manter o diretório fora do Git e não usar git add -f. A licença permite incorporar os efeitos ao jogo exportado.

1. Obtenha a cópia licenciada. Nesta estação ela está em D:\DESENVOLVIMENTO\VFX_TESTES\ARCFLUX_ADDON.
2. Na raiz do BLAST GRID, verifique git check-ignore -v addons/arcflux_fx/presets/3d/energy_beam_blue.tscn. A regra /addons/arcflux_fx/ deve aparecer antes da cópia.
3. Copie integralmente a subpasta addons/arcflux_fx da distribuição para o mesmo caminho no projeto. Preserve core, icons, nodes_2d, nodes_3d, palettes, presets e shaders. O projeto demo fica separado.
4. Abra o projeto no Godot 4.7.2 e aguarde a importação e o registro de classes. Não há plugin para habilitar. Confirme que git ls-files -- addons/arcflux_fx retorna vazio. Na instalação atual os 157 arquivos coincidiram por SHA-256 e nenhum estava rastreado.
5. Abra [o duelo](scenes/levels/hexapod_duel.tscn) e pressione F6. Para exportar com ARCFLUX, inclua todos os recursos ou inclua explicitamente os presets e dependências carregados dinamicamente. O export não foi testado.

O [adaptador](scripts/environment/reactor_flux.gd) carrega presets por caminho, sem classes comerciais exigidas no código do jogo. Sem a pasta, o jogo usa o plasma, arcos, faíscas e onda circular locais. Para testar essa rota sem mover arquivos, inicie o Godot com a variável de ambiente BLAST_GRID_NO_ARCFLUX definida e remova a variável antes da próxima execução normal. Instalações incompletas ou versões incompatíveis não foram validadas.

### Integração

- Energy Beam usa a direção e o comprimento resolvidos pelo combate. A colisão do addon está desligada. A carga e o aviso âmbar originais são mantidos e a emissão começa no disparo. O feixe dura 0,17 s com dissipação de 0,21 s. A versão normal acrescenta ramificações, iluminação e fumaça no impacto.
- Shock Field cobre 1,46 × 1,46 m durante a janela ativa da célula. Lightning Bolt marca a descarga. Tesla Coil atua no foco da tempestade sem gerar outra máquina. A versão reduzida dispensa a bobina e corta arcos, luzes e faíscas.
- EMP Shockwave usa o raio de 3,45 m do impacto. Electric Impact aparece no fim do feixe e ao acionar minas. Nenhum evento do addon aplica dano ou escolhe alvos.

### Verificação em câmera de jogo

[Teste gráfico](tests/arcflux53.gd) com perfil isolado em .godot/qa/reactor53, janela 1440 × 810, D3D12 Forward Mobile, RTX 3060 Ti, Godot 4.7.2. Execução direta por --script res://tests/arcflux53.gd --fixed-fps 60 --resolution 1440x810. BG_LOW seleciona o modo reduzido do teste. Capturas dirigidas com IA e movimento suspensos, áudio desligado e câmera normal de gameplay.

| Chamadas de desenho do quadro | Repouso | Feixe | Tesla | EMP |
|---|---|---|---|---|
| Normal | 518 | 538 | 536 | 518 |
| Reduzido | 518 | 529 | 534 | 506 |
| Alternativo sem ARCFLUX | 518 | 544 | 499 | 502 |

São amostras de quadros da cena inteira, sem medição de FPS sustentado ou tempo de GPU. O enquadramento muda entre o feixe e a tempestade. O teste com o addon desativado foi feito pela variável de ambiente. As três execuções terminaram com ARC OK. O erro de posição da ponta foi zero nas duas qualidades ARCFLUX. A verificação de combate registrou 23,845 m, duas bombas no feixe e uma terceira por reação em cadeia, três caixas em outro disparo, bloqueio por turbina e evasão lateral. Persistiu o aviso de certificados do Windows em modo headless.

[Aviso](.godot/qa/reactor53/warning.png) · [Feixe](.godot/qa/reactor53/beam.png) · [Tesla](.godot/qa/reactor53/tesla.png) · [EMP](.godot/qa/reactor53/emp.png) · [Reduzido](.godot/qa/reactor53/beam_low.png) · [Alternativo](.godot/qa/reactor53/beam_fallback.png)

[Log normal](.godot/qa/reactor53/normal.log) · [Reduzido](.godot/qa/reactor53/low.log) · [Alternativo](.godot/qa/reactor53/fallback.log) · [Combate](.godot/qa/reactor52/chain53.log)
