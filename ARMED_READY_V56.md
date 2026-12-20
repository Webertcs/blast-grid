# BLAST GRID V5.6 — Armed & Ready

Relatório para homologação manual • Sector 05 • 19/12/2026

## Auditoria e preservação

O Blender 5.3.0 foi localizado em `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`. A execução usou modo de fundo e configurações de fábrica. O Godot instalado é o 4.7.2. Os três GLBs foram usados como entradas, sem regravação. A importação do Godot gerou as texturas e metadados dos dois modelos novos.

O ASH mede aproximadamente 1,90 unidade na malha de repouso. A armadura contém 28 ossos. O Godot representa o prefixo `mixamorig:` como `mixamorig_`. Foram usados Spine2, Neck, Arm, ForeArm e Hand dos dois lados. HandMiddle4 dá a direção aproximada de cada mão. Não há cadeias individuais para fechar os dedos.

Os 12 clipes originais são Running, Walking, ash_place_bomb, Combat_Stance, Dead, Female_Crouch_Pick_Throw_Forward, Forward_Roll_and_Fire, Hit_Reaction, Idle, run_fast_3, victory e walking_2_inplace. O controlador anterior e o roll derivado em tempo de execução foram mantidos.

E estava livre. F já pertencia à ARC-X. Espaço continua com bombas, Q com Nitro, Shift com corrida e WASD ou setas com movimento. Os botões DRAW/STORE e ARC-X não capturam foco de teclado. A implementação está na sessão do reator. Nenhum desbloqueio é gravado na campanha.

## Animação e reprodução

`tools/armed_poses.py` importa o esqueleto no Blender, resolve as cadeias dos braços por IK analítica, avalia as matrizes de pose e exporta amostras de rotações, orientação, posição e peso de empunhadura. `tools/armed_library.gd` converte essas amostras em `assets/characters/ash/armed_poses.res`. O jogo utiliza o recurso pronto e dispensa o Blender.

| Camada | Duração | Uso |
|---|---:|---|
| draw | 0,875 s | Retirada pelo ombro direito e entrada da mão de apoio |
| store | 0,792 s | Retorno às costas |
| combat | 2,500 s | Respiração e guarda baixa |
| walk | 1,167 s | Fase da caminhada original |
| run | 0,625 s | Fase normalizada da corrida original |
| aim | 1,667 s | Alinhamento com o chefe |
| fire | 0,292 s | Recuo e retorno |

São camadas de tronco e braços exportadas por um conversor próprio. Não são sete animações independentes de corpo inteiro. `armed_pose.gd` usa SkeletonModifier3D para aplicar as rotações, manter o rifle preso ao tórax quando guardado e corrigir o alcance dos pulsos durante a mistura. As pernas mantêm os ciclos originais. A biblioteca usa referenciais de repouso e requer esse modificador.

Para regenerar a biblioteca na raiz, com o Godot já importado, execute no PowerShell usando o caminho do executável local do Godot em $Godot.

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' -b --factory-startup --python-exit-code 1 -P tools/armed_poses.py
& $Godot --headless --script tools/armed_library.gd
```

## Arma e colisão

`ranged_weapon.gd` concentra coleta, estados, comandos, HUD, alvo e munição. O adaptador `arc_x.gd` define malha, cano, dano e efeitos. A arma aparece guardada e mantém o saldo ao alternar. O HUD começa em 5/5. Só há disparo em posição pronta e com o Hexapod ativo.

O rifle usa escala 0,49 e rotação de 90° em Y. Um marcador na ponta do cano fornece a origem comum do clarão, áudio railgun-shot.wav, rastro e raio de colisão. A consulta auxiliar do peito ao cano cancela o disparo sem custo se o cano atravessaria cobertura. Um obstáculo à frente do cano ou o escudo ativo consome um tiro e bloqueia o dano. Um acerto válido causa dois pontos, até dez por missão. O efeito usa Railgun azul do ARCFLUX, núcleo branco, faíscas e fumaça. A luz adicional é omitida na qualidade reduzida.

## VITAL CORE

No início do Sector 05, as caixas elegíveis são embaralhadas. Cada caixa tem uma tentativa de 0,5% até o primeiro sucesso. A ordem de abertura não interfere. Caixas eletrificadas participam. As quatro galinhas e a ARC-X têm caixas reservadas. O núcleo aparece ao lado da melhoria normal. Não há reposição após coleta ou destruição.

A cápsula fornecida recebeu dois corações facetados com emissão pulsante. Não há aro nem legenda. A coleta aguarda 500 ms e ignora a explosão de origem. Com três vidas, o item permanece disponível. Com uma ou duas, recupera até três. O som exclusivo combina três notas sintetizadas no jogo.

## Validação direcionada

Os dois testes finalizaram com código 0 no Godot 4.7.2 nas cenas hexapod_duel e reactor_core_05.

- `tests/secret55.gd` foi adaptado ao saque obrigatório. Confere caminhos, galinhas, caixa da arma, E/F, blindagem, escudo, parede, mudanças de estágio e cinco disparos.
- `tests/armed56.gd` força a seleção antes do carregamento da missão apenas em depuração. O jogo de lançamento ignora a marca de teste. Verifica limite por missão, recuperação, controles por toque simulado, saque, armazenamento, saldo, recuo, mira e origem do tiro. A distância medida dos pulsos aos apoios foi inferior a 1 mm nas amostras estáveis de repouso, caminhada e corrida. As velocidades medidas foram 3,5 e 6 unidades/s.
- O teste de armamento também passou sem ARCFLUX e sem a biblioteca local de áudio. Os recursos comerciais continuam ignorados pelo Git.
- As capturas locais em OpenGL Compatibility permitiram revisar costas, saque, empunhadura, disparo, item e HUD. A câmera auxiliar existiu somente na prévia, sem alteração nas cenas.

## Distribuição e regressão nos cinco setores

A sessão calcula caminhos ortogonais da posição inicial do ASH até uma célula de plantio vizinha a cada caixa, mantendo as demais caixas sólidas. Galinhas, bônus temporários e VITAL CORE são sorteados apenas nessa inicialização. Capacidade e alcance mantêm a alternância original. A recarga de Nitro continua sujeita à disponibilidade na coleta.

A célula de origem é marcada antes da criação dos itens. Pausar, retomar ou perder uma vida preserva a distribuição e as caixas já abertas. Reiniciar a missão cria uma nova sessão. O formato de blast_grid.cfg não mudou.

O teste `tests/rewards56.gd` grava uma campanha de teste com um campo desconhecido em perfil isolado. O SHA-256 do arquivo permaneceu igual após as verificações de pausa, perda de duas vidas, reabertura e coleta. O teste também confirmou os caminhos liberando apenas a caixa examinada.

| Cenário | Caixas com acesso confirmado |
|---|---:|
| Industrial Factory | 27/27 |
| Secret Laboratory | 29/29 |
| Cargo Bay | 22/22 |
| Biogenesis | 25/25 |
| Reactor Core | 28/28 |
| Duelo separado | 28/28 |

As 31 suítes de tests/ terminaram com código 0, incluindo capturas, medições e simulações. Os testes de áudio usaram tempo real. Foram preservadas as sequências de patrulha com semente fixa. O teste de navegação repetido isoladamente passou em 43 verificações sem repetir o alerta de carga do Jolt visto na execução simultânea. Os registros ficam em .godot/qa/rewards56/.

O Godot recorreu ao caminho textual da textura arc_x_rifle_2.png por um aviso de UID. Algumas suítes registraram objetos ou recursos ainda em uso ao encerrar. Os resultados não comprovam ausência de vazamentos em partidas longas. A restrição de depuração foi verificada no código e nos testes do editor, sem exportar uma versão comercial.

## Pendências de homologação

Validar em aparelho físico o uso simultâneo de direção, saque e tiro. Jogar a missão completa para avaliar deslocamento lateral e de costas, transições perto de paredes e volume com a música. Os testes carregaram as duas cenas e anteciparam o encontro com o chefe. Não simularam uma partida inteira nem estimaram a frequência por milhares de caixas.

Os pulsos são referências geométricas. Sua precisão não garante contato perfeito entre dedos, coronha, tecido e malha em todas as poses. Se houver interseção, ajustar os pontos RIGHT_GRIP e LEFT_GRIP em conjunto com os alvos em armed_poses.py e regenerar a biblioteca. Para fechar dedos individualmente será necessário um rig derivado com falanges e pesos de pele. Para passadas laterais dedicadas, criar ciclos de strafe compatíveis com a locomoção atual.
