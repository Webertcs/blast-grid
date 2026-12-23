# Phantom Complex V7.4A — Gameplay

Base local V7.3 do backup .godot/backup73_20261222112027. Arena mantida.

## Regras

- A missão começa com 3 vidas, 1 bomba e alcance 2. BOMB e RANGE acrescentam uma unidade cada. Laboratórios mantêm 2 bombas e alcance 3.
- Com 3 vidas, LIFE e VITAL CORE permanecem no chão sem contar coleta. LIFE soma 1 e VITAL CORE soma 2 até o teto de 3. Mantido o sorteio de 0,5% por caixa elegível, encerrado no primeiro sucesso.
- Conforme bomb_system.gd e vault_session.gd da V6.4.2, ASH pode sair e voltar pela bomba. A grade ainda bloqueia terreno, caixas e portão. Bombas continuam reservadas para posicionamento, inimigos e chute. Nenhum corpo físico novo.
- HEAVY GUARD reutiliza shield_guard.glb, animação, cilindro e 2 pontos de armadura. Sem campo azul ou defesa frontal. O aviso de IMPACT antecede o golpe com inclinação e tremor breve. REPULSOR interrompe e empurra. Controles de HUD não utilizados por unidades comuns são liberados na saída.

## Validação direcionada

Godot 4.7.2 com APPDATA e LOCALAPPDATA apontando para .godot/qa/v74a. Argumentos --headless --fixed-fps 60 --quit-after 230 --script tests/phantom74a.gd. Log em .godot/qa/gameplay74a.log.

Quatro grupos passaram na execução final. Foram verificados atributos e coletas controladas, saída e retorno com movimento, pavio e cadeia, dano frontal e traseiro, execução do impacto, reação ao REPULSOR e chute com prazo de detonação preservado. O ensaio do guarda usa uma arena limpa para evitar o fogo residual da cadeia. O Godot registrou falha de leitura dos certificados do Windows. Sem erros de script na rodada final. A raridade foi conferida no código, sem simulação estatística. A expectativa antiga de defesa frontal em phantom73_motion.gd foi atualizada, sem rodar a suíte completa.

## Homologação manual por F6

1. scenes/levels/phantom_complex_07.tscn — conferir HUD 3/1/2 e evolução após BOMB e RANGE.
2. scenes/debug/phantom_arena.tscn — cruzar duas bombas antes do pavio, sair da área e observar a cadeia. Passar sobre LIFE com vida cheia, sofrer dano e voltar. Repetir com VITAL CORE se aparecer.
3. scenes/debug/phantom_enemies.tscn — conferir ausência de escudo, aviso HEAVY GUARD, animação, som e tremor do golpe. Usar REPULSOR durante a preparação e observar o recuo.

## V7.4B — Phantom Chambers

As duas câmaras do piso superior usam o controlador scripts/phantom/chamber.gd. A arena registra as luzes existentes e mantém a geometria, a grade e os modelos. A sessão controla a passagem do tempo, as explosões e a chegada da segunda onda.

- A cada 15 s de jogo, cada dispositivo camufla por 5 s as unidades comuns no mesmo piso em um raio de 3 células, medido do centro. A cobertura acompanha a unidade após ela sair do raio. O shader óptico existente mantém as colisões e o dano. O Prime fica fora do pulso.
- Ao atingir a base, a explosão para na parede e corta a energia por 30 s. Só a cobertura da câmara atingida termina. Novos impactos durante a recuperação não reiniciam a contagem. A volta da energia emite um pulso imediato. A pausa congela os prazos.
- Nos 3 s anteriores à onda 2, as câmaras disponíveis energizam. Cada uma pode receber um dos cinco soldados comuns. Saídas indisponíveis usam o restante dos pontos seguros. O total continua em 12 unidades. Não há produção periódica nem exigência de desativação para extrair.
- Núcleo pulsante, luz, arcos, distorção, faíscas, fumaça e áudio usam recursos locais. Efeitos reduzidos limitam partículas e arcos.

### Validação direcionada

Godot 4.7.2 headless, 60 fps fixos. Isolar APPDATA e LOCALAPPDATA em .godot/qa/v74b. Executar com --script tests/phantom74b.gd --quit-after 1600. Log em .godot/qa/gameplay74b.log.

Seis grupos aprovados. Ambos os pulsos, dano e retorno à visibilidade. Bomba, pausa e recuperação independente. Bloqueio e saída por movimento. Onda reduzida em efeitos com uma saída indisponível. Extração, gravação e replay. Duas chegadas dentro das 12 unidades. O teste acelera o relógio e remove inimigos para avançar ondas, depois caminha até a saída. O perfil isolado simula a conclusão do Sector 06 para liberar o botão de replay. Os quatro grupos da V7.4A também passaram. Ambos os testes descarregam a cena antes de sair. Nas rodadas finais restou a falha de acesso aos certificados do Windows.

### Homologação por F6

1. scenes/debug/phantom_arena.tscn — subir ao piso superior e atingir a base de uma câmara com uma bomba. Comparar as luzes, faíscas, fumaça e som com a outra câmara. Pausar e confirmar o retorno após 30 s de jogo. Este laboratório não gera ondas.
2. scenes/levels/phantom_complex_07.tscn — atrair inimigos até uma câmara antes do pulso. Conferir distorção, dano e retorno após 5 s. Atingir a câmara durante outro pulso para antecipar a revelação. Observar a carga e as chegadas ao fim da primeira onda, mantendo ASH longe das saídas. Repetir com efeitos reduzidos. A apresentação visual e a mixagem sonora aguardam avaliação manual.

## V7.4C — Phantom Overdrive

Backup incremental .godot/backup74b_20261222161847 com 52 arquivos conferidos por hash antes das alterações.

### 1. Hellfire Sweep
Implementada varredura de cinco fileiras com até sete células de largura, uma faixa livre, aviso de 0,82 s e fogo por 0,82 s. As chamas não destroem caixas nem itens. Células com recompensas expostas ficam fora da ignição.

### 2. Tesla Storm
Implementadas 4 a 6 descargas em células distintas quando há espaço livre. O piso acende 0,86 s antes de cada raio. A linha de efeito é verificada novamente no impacto. Raios ARCFLUX recebem um clarão e partículas locais, inclusive sem o complemento.

### 3. Dual Plasma Barrage
Implementadas 2, 3 ou 4 salvas duplas com recuo, projéteis, previsão limitada a uma célula e voo de 0,62 a 1 s. Impactos verificam obstrução e distância. Luzes extras ficam desligadas em efeitos reduzidos.

### 4. Titan Earthquake
Golpe animado com tremor, faíscas e frentes de impacto em três anéis sucessivos. Uma onda em P1, duas em P2 e P3. A faixa norte fica livre e cada célula recebe aviso antes do dano.

### 5. Reactor Overdrive
Ao cruzar 15 de blindagem, o Prime entra em P3 e prepara a sequência Tesla, plasma, fogo e Core Overload após a ação em curso. Ataques sucessivos têm avisos próprios. O núcleo superaquecido pulsa e solta fumaça. O resfriamento imobiliza o boss por 3 s e dobra o dano recebido.

### Balanceamento e continuidade

| Fase | Blindagem | Preparação normal | Intervalo após ação ofensiva |
| --- | --- | --- | --- |
| P1 | 50–36 | 1,31 s | 2,15 s |
| P2 | 35–16 | 1,17 s | 1,55 s |
| P3 | 15–1 | 1,03 s | 1,05 s |

A entrada automática no Overdrive tem 1,25 s de preparação. A combinação usa 0,87 s entre habilidades antes dos avisos de piso ou do voo dos disparos. O ciclo alterna ataques e evita o terremoto distante. O chute continua contextual e os reforços permanecem limitados a duas chamadas. A sessão mantém a imunidade de 2,6 s após dano. O REPULSOR interrompe ações e limpa a sequência. Cada explosão direta de bomba remove 5 de blindagem ou 10 no resfriamento.

O controlador scripts/phantom/overdrive.gd usa o relógio da sessão, a grade, os desníveis e a linha de efeito existente. Os ataques não removem caixas ou recompensas. Os sinais combinam anéis de piso, avisos do HUD, áudio, partículas, luzes e ARCFLUX quando disponível. A pose dos braços é aplicada sobre a animação importada. Nenhum modelo ou recurso externo novo.

### Laboratório F6

Abrir scenes/debug/phantom_prime.tscn no editor. Os controles existem apenas nesta cena em builds de depuração. O Prime começa a duas células de ASH. Selecionar o estágio antes da habilidade. A seleção individual suspende a IA automática do Prime depois do ataque. As outras unidades continuam ativas.

| Tecla | Função |
| --- | --- |
| F1 / F2 / F3 | P1, P2 ou P3 com 50, 35 ou 15 de blindagem e IA automática |
| 1 / 2 / 3 | Hellfire Sweep, Tesla Storm ou Dual Plasma Barrage |
| 4 / 5 | Titan Earthquake ou Reactor Overdrive |
| 6 / 7 | Phantom Cloak ou Reinforcement |
| 8 / 9 | Core Overload ou Bomb Kick, que requer bomba adjacente e destino livre |
| 0 / R | Retomar IA automática ou reiniciar o laboratório |

Verificar pelo F6 a leitura dos avisos e das faixas de fuga, a altura dos disparos nos dois braços, o golpe contra o chão, o volume dos sons, o contraste do núcleo e a duração percebida das janelas de resposta. Na missão oficial scenes/levels/phantom_complex_07.tscn, conferir o combate após as ondas, sem comandos de depuração.

### Testes direcionados da V7.4C

Godot 4.7.2 em modo headless, APPDATA e LOCALAPPDATA isolados em .godot/qa/v74c. Argumentos --headless --fixed-fps 60 --quit-after 3900 --script tests/phantom74c.gd. Segunda rodada com TEST_LOW_FX=1 e BLAST_GRID_NO_ARCFLUX=1.

Os 11 grupos passaram em ambos os perfis. Foram verificados os quatro ataques individuais, esquiva da cortina por movimento, obstrução do plasma, reinício, camuflagem e limite de chamadas, transições de blindagem e combinação até o dano dobrado, controles e REPULSOR, além de dez detonações comandadas para vencer só com bombas. A verificação inclui pausa durante a varredura e alvos obstruídos ou em outro piso. Logs em .godot/qa/gameplay74c.log e .godot/qa/gameplay74c_low.log.

Regressões aprovadas em tests/phantom74a.gd (4 grupos) e tests/phantom74b.gd (6 grupos). A falha de leitura do repositório de certificados do Windows permaneceu nos quatro logs. Sem erros de script ou alertas de recursos nas rodadas finais. Os ensaios controlados não medem desempenho gráfico, qualidade audiovisual ou dificuldade de uma partida completa. ARC-X e NITRO mantiveram o código anterior e aguardam verificação manual em combate.

## V7.4D — Phantom Aggression

### Diagnóstico e ajustes

Na V7.4C, P1 e P2 compartilhavam um ciclo de sete ações com só uma varredura. A mudança de fase mantinha o índice do ciclo. Em P3 o Overdrive ainda precisava terminar Tesla e plasma antes de iniciar as chamas. Uma luta curta podia acabar antes disso. A aproximação e a exigência de visão livre também atrasavam ações.

- P2 reinicia a rotação com Hellfire e reserva três posições em nove para ele. P3 abre o Overdrive com fogo no mesmo piso quando o caminho está livre. A IA alterna plasma e Tesla mesmo se ASH mudar de velocidade. Prioriza plasma em movimento e Tesla contra alvo parado quando a alternância permite. O terremoto exige o mesmo pavimento a até 8 unidades de mundo.
- O Prime acelera a aproximação em 38% quando distante ou em outro nível. O alcance de decisão passou de 14 para 16 unidades. Mantidos os testes de linha livre. Se perder visão durante a combinação, ele volta a perseguir. O chute tem prioridade entre ações, recarga de 3,2 s e preparação de 0,59 s. Verifica pavio, destino, reservas e posição de ASH antes de preparar e revalida o caminho na execução.
- Hellfire alterna eixos e sentidos numa área de até 7 por 9 células. Escolhe uma saída vizinha livre e deixa a faixa correspondente sem fogo. Sem saída, cancela a cortina. Cada fileira avança em 0,18 s. Mantidos o aviso de 0,82 s, as chamas por 0,82 s, o áudio e a proteção de itens expostos. A fuga não depende de REPULSOR.
- Blindagem 50, fases 50–36, 35–16 e 15–1. Recuperação ordinária de 1,65 / 1,06 / 0,72 s. O Overdrive prepara em 0,94 s, encadeia ações com 0,69 s de preparação e sinaliza Core Overload por 1,48 s. O resfriamento dobra o dano por 2 / 1,75 / 1,45 s, com intervalo mínimo de 14 s entre ativações automáticas. O Prime permanece vulnerável durante todo o combate.
- A rotina de explosão já percorria os inimigos uma vez por bomba e verificava se a célula do alvo pertencia à área. Não foi necessário alterar o dano. Uma explosão isolada em 10 células retirou 5 pontos. Duas bombas em cadeia retiraram 10 no total. No resfriamento, um único acerto pode retirar 10. Nenhum dano por quadro foi acrescentado.

### Evidência da seleção automática

Godot 4.7.2 headless com efeitos reduzidos. Executar tests/phantom74d.gd com --fixed-fps 60 --quit-after 35000 e APPDATA e LOCALAPPDATA isolados em .godot/qa/v74d. Registros locais em .godot/qa/baseline74d.log e .godot/qa/gameplay74d.log. O Godot registrou falha de leitura dos certificados do Windows. Sem erro de script na rodada final.

Foram comparadas três lutas na V7.4C e três na V7.4D na cena oficial, sementes 7404–7406. O teste elimina as duas ondas iniciais e mantém ASH imune para observar a rotação até a derrota do boss. ASH fica parado na primeira luta e tenta patrulhar lateralmente até 5 e 11 unidades nas seguintes. Bombas de teste com pavio em células adjacentes oferecem oportunidades de chute. Detonações comandadas na célula do Prime a cada 9, 10 ou 11 s controlam a progressão das fases. Nenhuma habilidade foi escolhida pelo teste. Os ensaios medem seleção, temporização e dano ao boss. A dificuldade contra um jogador e a qualidade audiovisual precisam de homologação pelo F6.

Hellfire passou de 7 para 15 execuções, sendo 3 para 9 em P2 e 3 para 4 em P3. A amostra contém 14 varreduras completas com 16 a 29 células incendiadas. A última da luta 3 começou 0,9 s antes da derrota. As nove habilidades apareceram no conjunto. A rotação de P2 reinicia ao mudar de fase, então ações tardias como Cloak podem ficar de fora, como na luta 2. Na luta 1 o Prime caiu durante a preparação final do Core Overload. Na luta 2 a janela de 1,45 s terminou com o golpe fatal após 0,683 s. Na terceira, completou os 1,45 s. Das 32 detonações, três não acertaram, 28 causaram 5 e uma causou 10 no resfriamento.

### Homologação pelo F6

Abrir scenes/levels/phantom_complex_07.tscn para conferir o combate após as duas ondas. Para acesso rápido, abrir scenes/debug/phantom_prime.tscn e manter AUTO. Observar o chute com destino livre, a primeira varredura em P2 e a abertura do Overdrive em P3. Conferir a fuga pela faixa livre sem REPULSOR, a perseguição entre pisos e a oportunidade de preparar uma bomba durante o aviso de Core Overload.

### Contagens e cronologia da V7.4D

Os horários são segundos desde o início da medição do boss. A fase é a da execução. O intervalo é medido entre execuções consecutivas, incluindo preparação e deslocamento. O primeiro horário representa a espera inicial. As linhas de bomba indicam o dano da detonação e a blindagem restante.

| Habilidade | P1 | P2 | P3 | Total |
|---|---:|---:|---:|---:|
| BOMB KICK | 3 | 2 | 0 | 5 |
| CORE OVERLOAD | 0 | 0 | 2 | 2 |
| DUAL PLASMA BARRAGE | 2 | 3 | 3 | 8 |
| HELLFIRE SWEEP | 2 | 9 | 4 | 15 |
| PHANTOM CLOAK | 1 | 2 | 0 | 3 |
| REACTOR OVERDRIVE | 0 | 0 | 3 | 3 |
| REINFORCEMENT | 0 | 3 | 0 | 3 |
| TESLA STORM | 1 | 3 | 3 | 7 |
| TITAN EARTHQUAKE | 2 | 3 | 3 | 8 |

#### Luta 1 (19 habilidades, intervalo médio 3.96 s)

| Tempo | Fase | Evento | Intervalo (s) | Resultado |
|---:|---|---|---:|---|
| 5.617 | P1 | BOMB KICK | - |  |
| 7.450 | P1 | Bomba | - | Dano 0, restam 50 |
| 9.000 | P1 | Bomba | - | Dano 5, restam 45 |
| 11.267 | P1 | TESLA STORM | 5.650 |  |
| 17.050 | P1 | HELLFIRE SWEEP | 5.783 | 22 células |
| 18.017 | P1 | Bomba | - | Dano 5, restam 40 |
| 22.717 | P1 | TITAN EARTHQUAKE | 5.667 |  |
| 27.033 | P1 | Bomba | - | Dano 5, restam 35 |
| 27.583 | P2 | PHANTOM CLOAK | 4.867 |  |
| 29.717 | P2 | HELLFIRE SWEEP | 2.133 | 29 células |
| 34.617 | P2 | DUAL PLASMA BARRAGE | 4.900 |  |
| 36.050 | P2 | Bomba | - | Dano 5, restam 30 |
| 37.717 | P2 | BOMB KICK | 3.100 |  |
| 39.483 | P2 | Bomba | - | Dano 0, restam 30 |
| 39.850 | P2 | TITAN EARTHQUAKE | 2.133 |  |
| 45.067 | P2 | Bomba | - | Dano 5, restam 25 |
| 45.450 | P2 | HELLFIRE SWEEP | 5.600 | 29 células |
| 50.350 | P2 | TESLA STORM | 4.900 |  |
| 54.083 | P2 | Bomba | - | Dano 5, restam 20 |
| 55.750 | P2 | REINFORCEMENT | 5.400 |  |
| 57.883 | P2 | HELLFIRE SWEEP | 2.133 | 24 células |
| 62.783 | P2 | PHANTOM CLOAK | 4.900 |  |
| 63.100 | P2 | Bomba | - | Dano 5, restam 15 |
| 64.067 | P3 | REACTOR OVERDRIVE | 1.283 |  |
| 64.983 | P3 | HELLFIRE SWEEP | 0.917 | 29 células |
| 68.450 | P3 | TESLA STORM | 3.467 |  |
| 71.500 | P3 | Bomba | - | Dano 5, restam 10 |
| 72.117 | P3 | Bomba | - | Dano 5, restam 5 |
| 72.783 | P3 | TITAN EARTHQUAKE | 4.333 |  |
| 76.950 | P3 | DUAL PLASMA BARRAGE | 4.167 |  |
| 81.133 | P3 | Bomba | - | Dano 5, restam 0 |

#### Luta 2 (15 habilidades, intervalo médio 4.56 s)

| Tempo | Fase | Evento | Intervalo (s) | Resultado |
|---:|---|---|---:|---|
| 5.617 | P1 | BOMB KICK | - |  |
| 7.450 | P1 | Bomba | - | Dano 5, restam 45 |
| 10.000 | P1 | Bomba | - | Dano 5, restam 40 |
| 15.867 | P1 | DUAL PLASMA BARRAGE | 10.250 |  |
| 20.017 | P1 | Bomba | - | Dano 5, restam 35 |
| 20.600 | P2 | HELLFIRE SWEEP | 4.733 | 28 células |
| 25.500 | P2 | TESLA STORM | 4.900 |  |
| 30.033 | P2 | Bomba | - | Dano 5, restam 30 |
| 30.900 | P2 | TITAN EARTHQUAKE | 5.400 |  |
| 36.500 | P2 | HELLFIRE SWEEP | 5.600 | 23 células |
| 39.483 | P2 | Bomba | - | Dano 5, restam 25 |
| 40.050 | P2 | Bomba | - | Dano 5, restam 20 |
| 41.400 | P2 | DUAL PLASMA BARRAGE | 4.900 |  |
| 46.033 | P2 | REINFORCEMENT | 4.633 |  |
| 48.167 | P2 | HELLFIRE SWEEP | 2.133 | 29 células |
| 50.067 | P2 | Bomba | - | Dano 5, restam 15 |
| 51.883 | P3 | REACTOR OVERDRIVE | 3.717 |  |
| 52.800 | P3 | HELLFIRE SWEEP | 0.917 | 25 células |
| 56.267 | P3 | TESLA STORM | 3.467 |  |
| 60.083 | P3 | Bomba | - | Dano 5, restam 10 |
| 60.600 | P3 | TITAN EARTHQUAKE | 4.333 |  |
| 64.767 | P3 | DUAL PLASMA BARRAGE | 4.167 |  |
| 69.417 | P3 | CORE OVERLOAD | 4.650 | Janela de 1.45 s |
| 70.100 | P3 | Bomba | - | Dano 10, restam 0 |

#### Luta 3 (20 habilidades, intervalo médio 4.29 s)

| Tempo | Fase | Evento | Intervalo (s) | Resultado |
|---:|---|---|---:|---|
| 5.617 | P1 | BOMB KICK | - |  |
| 7.450 | P1 | Bomba | - | Dano 0, restam 50 |
| 11.000 | P1 | Bomba | - | Dano 5, restam 45 |
| 17.417 | P1 | DUAL PLASMA BARRAGE | 11.800 |  |
| 22.017 | P1 | Bomba | - | Dano 5, restam 40 |
| 22.150 | P1 | HELLFIRE SWEEP | 4.733 | 16 células |
| 27.817 | P1 | TITAN EARTHQUAKE | 5.667 |  |
| 32.683 | P1 | PHANTOM CLOAK | 4.867 |  |
| 33.033 | P1 | Bomba | - | Dano 5, restam 35 |
| 35.417 | P2 | HELLFIRE SWEEP | 2.733 | 20 células |
| 38.783 | P2 | BOMB KICK | 3.367 |  |
| 39.483 | P2 | Bomba | - | Dano 5, restam 30 |
| 40.917 | P2 | TESLA STORM | 2.133 |  |
| 44.050 | P2 | Bomba | - | Dano 5, restam 25 |
| 46.317 | P2 | TITAN EARTHQUAKE | 5.400 |  |
| 51.917 | P2 | HELLFIRE SWEEP | 5.600 | 23 células |
| 55.067 | P2 | Bomba | - | Dano 5, restam 20 |
| 56.817 | P2 | DUAL PLASMA BARRAGE | 4.900 |  |
| 61.450 | P2 | REINFORCEMENT | 4.633 |  |
| 63.583 | P2 | HELLFIRE SWEEP | 2.133 | 20 células |
| 66.083 | P2 | Bomba | - | Dano 5, restam 15 |
| 67.300 | P3 | REACTOR OVERDRIVE | 3.717 |  |
| 68.217 | P3 | HELLFIRE SWEEP | 0.917 | 18 células |
| 71.500 | P3 | Bomba | - | Dano 5, restam 10 |
| 71.683 | P3 | TESLA STORM | 3.467 |  |
| 76.017 | P3 | TITAN EARTHQUAKE | 4.333 |  |
| 77.100 | P3 | Bomba | - | Dano 5, restam 5 |
| 80.183 | P3 | DUAL PLASMA BARRAGE | 4.167 |  |
| 84.833 | P3 | CORE OVERLOAD | 4.650 | Janela de 1.45 s |
| 87.217 | P3 | HELLFIRE SWEEP | 2.383 |  |
| 88.117 | P3 | Bomba | - | Dano 5, restam 0 |

## V7.4E — Blast Balance

Backup incremental .godot/backup74d_20261222170846. Os 63 arquivos foram comparados por hash antes da edição.

### 1. Recompensas
A missão começa com 3 vidas, 1 bomba e alcance 2. Sorteio sem reposição entre caixas vizinhas à área alcançável desde o início. Três B+1, três F+1, três LIFE, uma ARC-X com 5 disparos e um cartucho de 3. Capacidade total de 8, em qualquer ordem de coleta. VITAL CORE mantém o sorteio de 0,5% por caixa restante e limite de um. As regras de recuperação da V7.4A continuam em vigor.

### 2. Ondas e coordenação
Primeira onda com 12 unidades e segunda com 16 (6 soldados, 4 drones, 3 Heavy Guards e 3 Elites). A dupla das câmaras integra a contagem. As unidades comuns perseguem de mais longe, alertam aliados próximos e escalonam as preparações de ataque. A navegação procura reservar uma saída para ASH. Metade dos drones recebe uma carga de uso único.

### 3. Perigos
As grelhas e tubulações do piso inferior e as bordas dos fossos superiores alternam entre descargas e chamas. Cada ponto precisa preservar a conectividade da área caminhável. Aviso de 1,65 s, atividade por 1,35 s, recuperação de 3,6 s. Sem novo colisor. As cargas dos drones têm pavio próprio de 1,22 s após a preparação e não iniciam uma nova ocorrência ambiental enquanto estão no chão. As fontes de dano não apagam itens nem alteram o pavio das bombas de ASH.

### 4. Phantom Prime
Mantidos os 50 pontos, as nove habilidades e as decisões da V7.4D. Cada bomba causa 3 pontos ou 6 com o núcleo exposto. São necessárias 17 explosões normais para derrotar o Prime sem arma.
