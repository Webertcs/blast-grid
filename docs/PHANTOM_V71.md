# Phantom Complex V7.1
Base 0da63b4. Backup SHA-256 conferido de 124 arquivos em .godot/backup70_20261222095003. Referencia disponivel phantom_complex.png.
## A - Camera e piso
Godot 4.7.2, capturas em .godot/qa/v71_{35,38,42}.png. Escolha 38 graus, tamanho 13.45, eixo 4/24 do Cryogenic, interpolacao exponencial. Recorte por volume de Ash contra limites das malhas. Corrigidos contato coplanar de faixas e piso, suporte sobreposto a degraus e grelha no eixo das escadas. Planos 1-85. Nao foi isolada uma causa unica de cintilacao em movimento.

## B - Estrutura e materiais
Blender 5.3 tools/phantom71.py gera cinco GLB. Trelicas, pilares nos bloqueios existentes, dutos, tubos, rocha e caixa. Shader deck com normal derivada da textura, rugosidade e desgaste. Luz neutra e ambar. B.log confirmou capturas, mas Blender exportou cores brancas por padrao. Aplicada paleta por superficie no Godot. Reduzido desliga sombras e luzes perifericas. Conferir novamente na etapa E.

## C - Combate
C.log PASS captures. Caixa cargo71, recompensas de capacidade, alcance e vida dos setores anteriores, moldura do portao, barra X-07 conforme Frost Warden. Escudo hexagonal, varredura, propulsao, marcha procedural do Elite e camuflagem refrativa. Prime com largura reduzida a 93% e altura a 127%, preservado bloqueio por celula. Correcao de enquadramento apos capturas com topo do boss cortado. Validar combate natural e contato com corrimaos.

## D - Chegada
D.log PASS captures. Corredor com tubulacoes, materia texturizada, luz quente de recorte e preenchimento neutro no Prime. Mantidos 15 s, SKIP e gatilho da campanha. Ajuste de ganho sem audicao em aparelho. Inspecionados quadros de 1.5 e 8.85 s. Medicao D com grelhas individuais chegou a 506 draws no reduzido. Agrupar grelhas antes da validacao final.

## E - Validação integrada

Godot 4.7.2, dados de usuário isolados abaixo de .godot/qa. Logs e capturas permanecem locais nessa pasta.

- functional71.log, tests/phantom70.gd, headless a 60 Hz. PASS até replay. 464 células, 400 rotas, 36 caixas, 28 paredes, duas ondas de 12, 50 de blindagem, REPULSOR de 45 s, NITRO, toque, escadas, explosões, extração e save. Teste com invulnerabilidade e progressão controlada.
- E.log, tests/phantom71_capture.gd. Coleta e disparo real do ARC-X com alvo posicionado pelo teste. Munição 14 para 13, blindagem 50 para 48. PASS captures.
- floor71final.log, tests/phantom71_floor.gd. Pan horizontal de 1 pixel por quadro por 32 quadros em 1280 x 720. Em uma amostra do piso inferior, 0 de 53.196 diferenças de luminância acima de 0,12. Usar projeção da câmera e tamanho da imagem, pois viewport lógico 1152 x 648 e altura da textura reportada 800 não correspondem à captura. Descartar medições preliminares floor71 e floor71b. Não cobre toda a fase.
- RTX 3060 Ti, D3D12 Forward Mobile, sem VSync, mesma semente e toque desligado nos dois modos. 90 quadros em 325 ms normal e 144 ms reduzido. Último quadro com 883 e 360 chamadas. Grelhas em MultiMesh reduziram 146 chamadas em cada modo frente à etapa D. A V7.0 comparava também a interface touch e não controlava a semente entre modos. Amostra curta, sem extrapolar para celular.
- Capturas v71_spawn, research, below, stairs, units, prime, plasma, overview, mobile, 35, 38, 42, 1.5, 5.0, 8.85, 10.2 e 13.0 (prefixo v71_ e extensão png). Inimigos na cena de laboratório. Posições de Ash e Prime controladas para o registro do ataque.

### Retomada
Abrir scenes/debug/phantom_arena.tscn com F6 para percorrer as três escadas. Revisar a oclusão nas bordas, as sombras em movimento e o contato do Prime com corrimãos. Validar marcha procedural do Elite, áudio contínuo, legibilidade em equipamento móvel e partida sem assistência. Sem homologação visual definitiva. Não houve alteração nos setores anteriores nem commit.
