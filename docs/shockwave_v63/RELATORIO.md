# V6.3 • Shockwave

Base publicada d152f90. Alterações experimentais locais, sem checkpoint.

## Teste pelo F6

- [Cerco de 12 inimigos](../../scenes/debug/repulsor.tscn). Os seis guardas e seis drones aguardam a primeira descarga. Pressione R ou use o botão REPULSOR. F5 ou RESET recarrega a cena. A arena é uma instância do Vault com caixas removidas apenas na região do cerco.
- [Vault com REPULSOR e porta](../../scenes/debug/vault_shockwave.tscn). Combate normal desde o início. As cenas de treino não gravam o resultado da missão. A cena normal da campanha não instancia o poder.

## Implementação

O [controlador](../../scripts/systems/repulsor.gd) resolve o alcance horizontal de 2,5 células em 360 graus no evento de entrada. Não usa munição, vida, dano, escudo ou invulnerabilidade. A pausa suspende o relógio de jogo que controla os 45 segundos. O HUD mostra o tempo restante e sinaliza disponibilidade com aviso e som.

A descarga interrompe a preparação do tiro dos drones, o chute do Stalker e o ataque armado do Warden. Mísseis em voo continuam ativos. O atordoamento de 1,5 s inclui o Warden, que permanece no lugar. Os demais alvos percorrem até duas células em 0,32 s, com verificação da grade, caixas, bombas, diagonais, altura do piso e laterais de escada. Danos indiretos de perigos existentes permanecem possíveis.

A reação de ASH usa uma animação procedural de recuo e retorno no modelo, sem bloquear a locomoção. Os robôs inclinam e os drones oscilam. A onda usa ARCFLUX opcional, luz, partículas, distorção e tremor. O som combina impacto e descarga do banco local com alternativas internas. Nenhum arquivo comercial foi incorporado. O modo reduzido elimina distorção, cúpula e tremor. Sem ARCFLUX a onda usa um anel procedural.

## Evidências e limites

[Descarga e NITRO](shock.png) · [Reduzido](shock_low.png) · [Alternativa sem ARCFLUX em 4:3](fallback_tablet.png)

Godot 4.7.2, Windows, RTX 3060 Ti. Executar os scripts com APPDATA e LOCALAPPDATA sob uma pasta nova em .godot/qa por rodada. Para testes acelerados usar --headless --fixed-fps 60. Para capturas usar --resolution 1280x720 --fixed-fps 60. Os arquivos de saída ficam em .godot/qa.

- tests/shock63.gd passou nos dois modos. Tecla e toque injetados, 12 alvos, cancelamento da mira, alcance do empurrão de um drone, NITRO, pausa, perda de vida e expiração do stun. A jornada headless avançou os ticks de recarga, com proteção de teste contra morte depois da verificação de perda de vida. O teste posiciona o relógio nos limites finais. Paredes, caixa, escada e guarda-corpo foram verificados pela função de varredura.
- tests/gate64.gd verificou o Warden armado, a resistência física e a extração com o poder presente. O teste força o encontro e a remoção do boss.
- tests/shock_perf63.gd em 1280 × 720, sem fixed-fps, janela de 1,5 s por modo, limite de 120 FPS. Ativação completa 9,60 ms, média 59,3 FPS, maior intervalo 66,2 ms. Reduzido 4,82 ms, 60,0 FPS, maior intervalo 19,6 ms. Reset passou nos dois modos. A primeira execução antes do preparo dos efeitos registrou 148 ms de ativação. Medições curtas, sem garantia de estabilidade prolongada.
- Os testes gráficos também passaram em janela 1024 × 768 com BLAST_GRID_NO_ARCFLUX. Alguns processos headless acelerados registraram ObjectDB e recursos em uso ao encerrar. A origem não está isolada.

Pendências de homologação incluem toque simultâneo em telefone e tablet reais, avaliação de fuga sob pressão e inspeção manual de colisões em todas as aproximações diagonais, bombas em movimento e degraus. O teste de grade não comprova todas as combinações físicas.
