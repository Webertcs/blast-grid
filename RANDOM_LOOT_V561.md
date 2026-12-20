# BLAST GRID V5.6.1 — Random Loot

## Diagnóstico

A sessão compartilhada pelas duas cenas continha a constante RIFLE_CELL com a coordenada (-5, 7). O filtro a excluía do sorteio de galinhas e VITAL CORE e a abertura da caixa consultava diretamente a constante. Não havia sorteio de arma para ser sobrescrito. As cenas não continham uma arma pré-posicionada. Não foi encontrada semente fixa no fluxo de produção. Os testes antigos consultavam a mesma constante e reproduziam a suposição de que sempre haveria espaço à direita da caixa.

## Correção

Ao criar a sessão, o gerador local de recompensas é inicializado com entropia nova. O mapa de caminhos registra uma célula livre de plantio acessível desde o ASH ao lado de cada caixa. Das 28 caixas acessíveis, duas abrigam galinhas fixas e duas recebem galinhas aleatórias. A ARC-X é escolhida uniformemente entre as 24 restantes. Há 26 posições possíveis entre tentativas porque duas galinhas mudam de lugar.

A arma é removida da lista antes do sorteio do VITAL CORE. Permanecem 23 tentativas possíveis de 0,5% até o primeiro sucesso, com limite de um núcleo por missão. A melhoria comum da caixa da arma é deslocada para a célula de plantio verificada. A posição da ARC-X pertence apenas à sessão. O mesmo endereço pode ser sorteado em tentativas consecutivas.

## Validação no Godot 4.7.2

| Cena | Processos novos | Posições distintas | Replay Mission | Posições distintas |
|---|---:|---:|---:|---:|
| hexapod_duel | 20 | 13 | 20 | 16 |
| reactor_core_05 | 20 | 14 | 20 | 17 |

[Coordenadas das 80 tentativas](RANDOM_LOOT_V561.csv). As colunas grid_x e grid_z usam células. As colunas world_x e world_z usam o passo de 1,55 unidade.

Cada início direto executou a cena real em outro processo sem janela e sem script de teste, com perfil temporário. O argumento de depuração apenas imprime o resultado do sorteio. Exemplo de reprodução com o executável instalado em $Godot:

```powershell
& $Godot --headless --quit-after 6 res://scenes/levels/hexapod_duel.tscn -- --audit-arc-x
& $Godot --headless --quit-after 6 res://scenes/levels/reactor_core_05.tscn -- --audit-arc-x
& $Godot --headless --fixed-fps 60 --script tests/random_loot561.gd
```

A inicialização direta exercitou o carregamento de cena usado por F6 sem acionar fisicamente o atalho do editor. O teste de replay usou o sinal do botão real na tela de derrota. A primeira sessão de cada cena serviu de preparação e não integra as 40 linhas de replay.

Em cada sessão de replay, o teste pausou e retomou a partida, retirou duas vidas, verificou a rota antes e depois da explosão, abriu a caixa por explosão e acionou a entrega de todas as outras caixas, inclusive uma notificação repetida. Confirmou uma única arma. Não houve força de VITAL CORE nesse teste.

As suítes random_loot561, secret55, armed56, rewards56 e fury54 terminaram com código 0. Houve avisos de objetos e recursos em uso no encerramento de alguns processos. A execução não mede vazamentos em partidas longas.
