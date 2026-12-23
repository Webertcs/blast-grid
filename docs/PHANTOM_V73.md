# Phantom Complex V7.3

Base 0da63b4. Backup local .godot/backup72_20261222103619 (150 arquivos conferidos). Mudancas de runtime restritas a scripts/phantom. Camada 64 para Ash e 128 para unidades. As unidades usam CharacterBody3D com cilindro e deslocamento varrido. A grade continua a definir terreno, rampas, paredes, caixas e limite do portao. Ash testa o bloqueio dos corpos antes de confirmar o passo. Contato corporal nao causa dano passivo. Ataques comuns exigem alcance, direcao e linha livre. A investida usa contato durante a trajetoria anunciada.

Os laboratorios usam a mesma colisao e o mesmo dano da campanha, incluindo imunidade inicial de tres segundos. O laboratorio arena nao inicia ondas. O lab de inimigos inicia quatro unidades e o lab prime inicia o boss. Os laboratorios nao gravam uma vitoria na campanha.

## Reteste F6
- scenes/debug/phantom_arena.tscn. Subir ao centro ate o indicador vermelho e cruzar a frente do portao para os dois lados. Voltar pelas escadas laterais.
- scenes/debug/phantom_enemies.tscn. Verificar bloqueio na lateral, esquiva durante a preparacao do Elite e REPULSOR. Observar a diferenca entre contato e ataque.
- scenes/debug/phantom_prime.tscn. Verificar circulacao e alcance das bombas.
- scenes/levels/phantom_complex_07.tscn. Homologar as duas ondas e a extracao.

## Evidencias
Godot 4.7.2, D3D12 Forward Mobile, RTX 3060 Ti. Os scripts abaixo requerem APPDATA isolado sob .godot/qa. Executar separadamente com --script tests/<arquivo>, --resolution 1280x720 --disable-vsync e --fixed-fps 60 para movimento, campanha e loot. Sem fixed-fps para o benchmark. Logs e PNG ficam em .godot/qa.
- phantom73_motion.gd / motion73.log. Sem reposicionar Ash. Portao fechado, travessia das tres escadas, NITRO, contato frontal, lateral e traseiro nas quatro classes. Unidades imobilizadas na afericao do contato e liberadas para atacar. Teste de defesa direcional, investida e esquiva, REPULSOR, alarme, grupo e cada classe sozinha descendo a escada central ate Ash.
- phantom73_loot.gd / loot73.log. Percurso real na arena com imunidade de teste, 36 caixas destruidas pelo pavio e 11 coletas na semente 73. Captura de execucao em 960x540.
- phantom73.gd / campaign73.log. O teste de integracao acelera as ondas removendo unidades e prepara o encontro por posicionamento controlado. Prime interrompido, sem dano de arma, 10 detonacoes comandadas. Abertura, caminhada final, salvamento e replay. Nao simula uma partida integral.
- phantom73_capture.gd / visual73.log. Capturas com posicoes controladas, teste do ARC-X e amostra curta de 90 quadros. Modo reduzido sem faiscas, vapor extra ou sombras de contato adicionais. A medicao de desktop nao valida celulares.
- tools/phantom73.py gera vent73.glb e bonnet73.glb no Blender 5.3. Materiais atribuidos localmente no Godot.
