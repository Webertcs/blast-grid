# BLAST GRID V3.2 — Enemy Evolution

[Demonstração MP4](.godot/qa/enemy32.mp4) · [Original AVI do Godot](.godot/qa/enemy32.avi) · [Registro dos modelos e termos comerciais](THIRD_PARTY_ASSETS.md)

## Inspeção e integração

Em 17/12/2026 os três originais foram renderizados em vistas frontal, lateral e oblíqua antes da integração. Cada GLB tem um nó de malha, uma primitiva indexada, 10.000 triângulos, um material PBR de dupla face e três PNG de 2048 × 2048 para cor, normal e rugosidade/metallic. Não havia esqueleto, clipes, pivôs de juntas ou objetos mecânicos independentes. A orientação útil é +Y para cima e +Z para frente nos dois personagens jogáveis. A origem de cada arquivo fica próxima do centro da caixa envolvente.

| GLB | Vértices com costuras | Dimensões locais X × Y × Z | Uso |
|---|---:|---|---|
| stalker | 10.197 | 0,600 × 0,718 × 1,912 | Escala 0,94. O eixo de giro foi deslocado ao longo do corpo para compensar a cauda. |
| juggernaut_armed | 12.221 | 1,775 × 1,903 × 0,982 | Escala 0,90. O reator fica no peito e o rifle está no braço direito. |
| juggernaut_hexapod | 10.518 | 1,783 × 0,612 × 1,903 | Reservado. Não há referência de execução nem malha derivada. |

Após unir posições coincidentes para análise de conectividade, cada malha apresentou um componente. A arma compartilha geometria com a mão. O rifle permanece com o antebraço, sem disparos ou dano próprios. Para desacoplar a arma futuramente, recomenda-se reconstruir a região de contato em Blender, fechar as superfícies, revisar as UVs e criar um encaixe na mão.

## Animação

`tools/bake_enemy32.gd` usa GLTFDocument para ler os originais e atribui até duas influências por vértice com zonas de transição nas juntas. `scripts/enemies/meshy_rig.gd` monta Skeleton3D e Skin e calcula transformações em espaço do modelo. O solver de duas barras posiciona joelhos e tornozelos no plano da passada. A fase segue a distância percorrida. A altura visual acompanha piso e esteira, sem mover a colisão. Os raios continuam em 0,42 e 0,54.

- **Stalker.** 17 ossos para chassi, quatro pernas, cauda e cabeça. Repouso, caminhada, corrida diagonal, alerta, postura baixa na fuga, preparação e extensão da pata no chute, recuo de dano e queda na destruição.
- **Juggernaut.** 11 ossos para tronco, pernas, pés, braços e empunhadura. Passada pesada, inclinação na curva, elevação e descida dos braços no Ground Shock, preparação e passada acelerada na investida, ativação do rifle e reator no pulso, chute, reação, recuperação e queda. A orientação da malha converge para a direção da investida durante o aviso. A passagem de estágio altera a emissão das áreas vermelhas do mapa de cor. O estágio final acrescenta variação de calor, desgaste e faíscas. A recuperação por superaquecimento mantém o ciano.
- As ações são poses procedurais combinadas com os efeitos existentes. O giro é uma inclinação durante a rotação. A fuga reaproveita o ciclo de marcha. A destruição usa tombamento e redução da malha junto à explosão existente. Não foram criados clipes exportáveis, simulação de fragmentação ou travamento exato das patas no solo.

## Otimização e medição

Cada modelo usa uma superfície, um shader compartilhado e parâmetros por instância. Os mapas de rugosidade e metalicidade compartilham uma textura. Os derivados normais usam 1024² com mipmaps e ocupam cerca de 5,76 e 6,26 MB em disco. Os reduzidos usam 512² e ocupam 1,88 e 2,02 MB. As texturas usam compressão sem perdas para armazenamento, sem exigir formato de compressão específico de GPU. O modo reduzido limita a frequência da pose, desativa a projeção de sombras desses modelos e preserva os 10.000 triângulos. O carregamento sob demanda evita manter as duas qualidades e os dois personagens residentes por padrão.

Godot 4.7.2, Forward Mobile, D3D12, GeForce RTX 3060 Ti. Comparação pelo mesmo roteiro de captura com janela de 1366 × 768. Os valores são de V3.1 → V3.2. A memória é o total reportado pelo Godot. GPU corresponde à mediana de 30 quadros após aquecimento.

| Enquadramento | Chamadas | Primitivas renderizadas | Memória em MiB | GPU em ms |
|---|---:|---:|---:|---:|
| Partida | 117 → 113 | 133.424 → 148.456 | 262 → 279 | 0,432 → 0,443 |
| Juggernaut | 107 → 105 | 137.378 → 147.770 | 231 → 247 | 1,187 → 0,787 |
| Reduzido | 117 → 113 | 74.870 → 82.386 | 261 → 266 | 0,633 → 0,267 |

A redução nas chamadas veio acompanhada de aumento de geometria e memória. Os tempos variaram entre rodadas. Em 1.200 atualizações headless por personagem, a função de pose levou em média 23,6 µs para o Stalker e 17,1 µs para o Juggernaut em qualidade normal. A medição exclui renderização e aplicação final da pele na GPU. Faltam testes em aparelhos reais e em builds exportadas. Em exportações que selecionam recursos individualmente, incluir os quatro arquivos de malha carregados por caminho.

## Verificação

Passaram 99 verificações de integração, 56 de tutorial e blindagem, 172 de navegação, 50 de Cargo Bay e 90 verificações novas em `tests/enemy32.gd`. Total de 467 sem falhas. Os testes novos incluem origem por SHA-256, integridade dos mapas, pesos, orientação, postura, raios, marcha, chute, ataques, estágios e descarte das malhas. A assinatura de geometria e esteiras manteve o valor da V3.1. O ambiente headless registrou o aviso de certificados do Windows e uma rodada de navegação registrou um aviso de capacidade do Jolt. Não houve erro de script nas rodadas finais.

O roteiro `tests/cargo_sim.gd` simulou 30 minutos com as sementes 42, 81, 456 e 789. As pausas máximas foram 44, 53, 42 e 76 quadros. As 300 bombas, eliminações, pontuações, caixas destruídas e ataques por estágio reproduziram as métricas da V3.1. ASH estava invulnerável na amostra ativa e o chefe foi isolado por estágio.

## Homologação visual

O roteiro `tests/enemy32_capture.gd` usa cenas controladas, incluindo poses dirigidas, reposicionamento entre demonstrações e enquadramentos de estúdio com cenário oculto. A visualização de partida usa a câmera do jogo. O vídeo contém 944 quadros a 60 fps em 1152 × 648. A gravação AVI foi convertida para MP4 com o Blender 5.3 instalado.

| Stalker | Juggernaut |
|---|---|
| [Modelo](.godot/qa/stalker32_model.png) | [Modelo](.godot/qa/juggernaut32_model.png) |
| [Partida](.godot/qa/stalker32_gameplay.png) | [Partida](.godot/qa/juggernaut32_gameplay.png) |
| [Corrida](.godot/qa/stalker32_run.png) | [Ground Shock](.godot/qa/juggernaut32_ground_shock.png) |
| [Chute](.godot/qa/stalker32_kick.png) | [Preparação da investida](.godot/qa/juggernaut32_charge.png) |
| | [Investida](.godot/qa/juggernaut32_dash.png) |
| | [Magnetic Pulse](.godot/qa/juggernaut32_magnetic_pulse.png) |
| | [Overdrive](.godot/qa/juggernaut32_overdrive.png) |

O rifle, as patas e a cauda podem ultrapassar os volumes físicos durante curvas fechadas. Recomenda-se revisar os pesos em câmera lenta nos limites das juntas, o contato dos pés em mudanças de direção, a leitura do reator pela câmera superior e a visibilidade em telas pequenas. As capturas e os vídeos estão no diretório local ignorado pelo Git.

## Alterações locais

Foram ajustados `scripts/enemies/stalker.gd`, `scripts/enemies/juggernaut.gd` e `THIRD_PARTY_ASSETS.md`. Foram adicionados o conversor, o rig, `scripts/enemies/meshy32.gdshader`, os quatro derivados `*_rig32*.res`, os dois roteiros de verificação e captura e este relatório. As representações anteriores foram mantidas em disco. Os hashes dos três GLBs e de `project.godot` permaneceram iguais aos iniciais. Branch `desenvolvimento-fase-02`, checkpoint `750e06d`, sem commit, push ou merge.
