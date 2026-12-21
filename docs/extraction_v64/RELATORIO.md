# V6.4 • Extraction Gate

Implementação local no Sector 06. O componente antigo usado nos demais setores está intacto. Sem commit desta etapa.

## Teste pelo F6

- [Porta isolada](../../scenes/debug/extraction_gate.tscn). A câmera enquadra a saída. Sem inimigos, a cena simula a derrota do Warden após três segundos. Aguarde o verde e caminhe para o norte. F6 reinicia a demonstração.
- [Vault com REPULSOR](../../scenes/debug/vault_shockwave.tscn). Complete o combate, siga até o canto nordeste e entre na zona da porta. Os dois laboratórios usam o modo de treino, sem gravar a vitória.
- [Campanha normal](../../scenes/levels/cryogenic_vault_06.tscn). Porta ativa, sem REPULSOR. A vitória nesta cena grava a progressão normal.

## Projeto

A geometria foi gerada em Blender 5.3 por [extraction_gate.py](../../tools/extraction_gate.py) e empacotada pelo [Godot](../../tools/pack_gate.gd). Moldura, duas folhas, pistões, faixas de risco e luzes usam texturas de aço e gelo existentes. O [componente](../../scripts/environment/armored_gate.gd) recebe a sessão e o ponto de referência. A integração em outro setor requer fornecer as mesmas interfaces de áudio, HUD, ator e câmera. Nenhum ativo pago novo.

A porta vermelha aguarda a segunda onda, a derrota do Warden e a eliminação dos reforços. A trava amarela dura 0,30 s antes de 0,85 s de deslizamento. Verde indica passagem liberada, com vapor e sinal sonoro. A porta é visual e não acrescenta colisores aos corredores. Conserva a zona original de 0,85 unidade na célula (9, −9). Atravessar é uma caminhada dirigida com câmera e escurecimento dentro da transição para o resultado.

Se ASH já estiver no ponto ao eliminar o último inimigo, o tempo e a movimentação param na condição original de vitória. O resultado só é processado após a abertura. Uma trava impede reentrada. O cálculo e a gravação permanecem na rotina original.

## Capturas reais do Godot

[Bloqueada](locked.png) · [Desbloqueando](unlock.png) · [Liberada](open.png) · [Extração](cross.png) · [Vault com poder](combined.png) · [Câmera de saída](walk.png) · [Tela 4:3](tablet.png)

## Validação

Godot 4.7.2 em Windows. Usar perfis temporários novos em .godot/qa para APPDATA e LOCALAPPDATA. reactor50 requer uma subpasta de .godot/qa/reactor50. Não executar a campanha automatizada no perfil de jogo.

- tests/gate64.gd passou nos testes separado e combinado. Verificou a sequência de estados, passagem por movimento controlado no laboratório, bloqueio com boss vivo, interrupção do ataque sem deslocamento ou dano, uma única tela de resultado e ausência de arquivo de progresso. O teste combinado monta o encontro e remove o Warden por código. As capturas gráficas usaram posicionamento controlado no limiar. A verificação posterior de caminhada até o limiar foi headless.
- tests/vault_campaign61.gd passou com a espera pela abertura. Conferiu onda, arsenal, voo, combate assistido, reforços, vitória, estrelas, pontuação, preservação do resultado do Reactor Core, replay e menu. vault61 e vault_walk61 passaram em estabilidade, bombas e travessia.
- Regressão de Factory e Laboratory com 43 verificações, Cargo Bay com 50 e Biogenesis com 92, zero falhas funcionais. reactor50 retornou REACTOR OK.
- Janelas de 1280 × 720 e 1024 × 768 testadas. Rodadas aceleradas registraram avisos intermitentes de ObjectDB e recursos em uso na saída, inclusive em testes anteriores. Causa não isolada. Não houve erro de script nas verificações finais.

Faltam homologação manual, partida integral em dificuldade normal e testes em telefone e tablet físicos. A simulação em PC não mede consumo ou desempenho nesses dispositivos.
