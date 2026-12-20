# Blast Grid V6.1 — Cryogenic Evolution

20 de dezembro de 2026 · Base 9dd183c · Godot 4.7.2 · Blender 5.3

## Homologação

Abra `res://scenes/levels/cryogenic_vault_06.tscn` e pressione F6. A arena é montada durante a inicialização. Pelo menu, conclua o Reactor Core para abrir a missão. A saída fica no canto nordeste, na célula (9, −9).

[Visão geral](overview.png) · [Escadas](stairs.png) · [Núcleo](core.png) · [Explosão](blast.png) · [Frost Warden](warden.png)

Capturas de [execução do Godot](capture.txt) com D3D12 Forward Mobile na RTX 3060 Ti. O script tests/vault_capture.gd posiciona ASH e prepara situações controladas de combate. A visão geral usa enquadramento de inspeção e oculta o HUD. As demais usam a câmera da partida. A pasta contém .gdignore para não importar os anexos no jogo.

## Alterações

- **Estabilidade.** A última vida disparava finish_game dentro do laço de dano. A limpeza do vetor invalidava os índices pendentes. A sessão agora remove zonas vencidas, acumula a ocorrência do contato e aplica um único dano depois da varredura. Perder uma vida sem morrer dispara a reação e a invulnerabilidade. Reiniciar recria a cena.
- **Escadas.** Cada raio de fogo compara células consecutivas. O limite de alcance da V6.0 permanece. Máquinas, laterais das rampas e bordas sem ligação bloqueiam o raio. A primeira caixa atingida é destruída e encerra aquele raio. O modelo da bomba usa altura local, o anel acompanha a inclinação e os chutes dos Stalkers percorrem até três células, verificando cada passagem. A projeção da chama cobre a célula e acompanha o declive.
- **Arte.** A estrutura original importava materiais com albedo RGB 0,906 e metalicidade zero. A geração no Blender passou a definir os nós Principled BSDF. A estrutura foi reexportada e empacotada com tools/vault_shell.py e tools/vault_pack.gd. Há faixas antiderrapantes, painéis, grelhas, balizamento, marcas nas caixas, sombras locais, condensação e iluminação nos acessos. O shader combina os pisos cryo e reactor em coordenadas do mundo. Gelo localizado com contorno irregular. O volume de jogo usa uma aproximação elíptica.
- **Câmera.** Mantida a projeção ortográfica para leitura da grade. Inclinação de aproximadamente 50° para 38° em relação ao chão, com pequeno deslocamento lateral, acompanhamento suavizado e transparência de equipamentos na linha de visão. Nenhuma câmera anterior foi editada.
- **Combate.** Seis guardas e quatro drones. Após aviso de 2,5 s, entram quatro guardas, dois Stalkers e quatro drones. A reserva dos dez locais verifica acessibilidade, distância mínima de 5 unidades de ASH, separação, bombas, fogo e vapor. Os inimigos penalizam rotas congestionadas. Os drones compartilham o intervalo de ataque. O Warden tem 40 de blindagem, três estágios, seis habilidades, propulsão com som espacial, imunidade a bombas no voo alto e dano dobrado no resfriamento. ARCFLUX e amostras locais do Reactor Core foram reutilizados.
- **Recompensas.** ARC-X aleatória com cinco tiros e dois cartuchos de três, com reserva antes de equipar. Quatro galinhas. Mantido o sorteio do VITAL CORE de 0,5% por caixa elegível restante até o primeiro sucesso. A mensagem de espera menciona o Frost Warden somente em cryo.
- **Campanha.** O identificador cryo usa uma seção própria no arquivo existente. A liberação depende da conclusão de reactor. Vitória exige a derrota do Warden, ausência de reforços e entrada na extração. O menu, a pausa, o resultado e o replay reconhecem a missão. Não há migração do salvamento.

## Evidências

| Teste | Resultado |
|---|---|
| [Estabilidade e bombas](vault61.txt) | Seis explosões sobrepostas, pelo menos 18 zonas, invulnerabilidade, última vida, cadeia com três bombas, bloqueios, posicionamento e oito sentidos de propagação e chute aprovados |
| [Travessia](vault_walk61.txt) | ASH atravessou os quatro acessos em ambos os sentidos dentro do enquadramento |
| [Campanha](vault_campaign61.txt) | Arsenal, ondas, ciclo de voo, seis habilidades, vitória por explosões, reforços, extração, gravação, replay, disparo e menu aprovados |
| [Factory e Laboratory](navigation_isolated.txt) | 43 verificações, zero falhas |
| [Cargo Bay](cargo.txt) | 50 verificações, zero falhas |
| [Biogenesis](biogenesis.txt) | 92 verificações, zero falhas |
| [Reactor Core](reactor50.txt) | Rotas, eventos periódicos e teste funcional aprovados |
| [Saque V5.6.1](random_loot561.txt) | 20 repetições por cenário, 15 posições distintas no duelo e 14 no Reactor Core |

Os testes usaram perfis separados em .godot/qa. Para repetir os testes V6.1, faça APPDATA e LOCALAPPDATA apontarem para um diretório novo sob .godot/qa antes de iniciar o Godot com `--headless --fixed-fps 60 --script tests/vault61.gd`. Repita para vault_walk61.gd e vault_campaign61.gd. O teste de campanha grava resultados fictícios e recusa perfis fora de .godot/qa. Verifique as linhas PASS e a ausência de SCRIPT ERROR.

## Limites da validação

O teste de campanha usa invulnerabilidade e aciona explosões nas posições dos alvos. Exercita um ciclo natural de voo e força os estados para conferir imunidade e 20 impactos duplos no resfriamento. O disparo da ARC-X foi testado separadamente no replay. Esses ensaios comprovam a mecânica e o fluxo, sem medir a dificuldade de uma vitória humana. A frequência estatística do VITAL CORE não foi reestimada.

O Godot headless registrou falta de acesso ao repositório de certificados do Windows. Uma [execução de navegação](navigation61.txt) registrou saturação do Jolt. A repetição isolada concluiu as 43 verificações sem repetir o aviso. A primeira rodada de navegação teve limite de quadros insuficiente e o Reactor Core exigiu seu diretório próprio de QA. Os resultados acima são das execuções completas.

Na homologação manual, conferir leitura dos degraus e das caixas, oclusão ao passar junto às máquinas, volume dos propulsores, margem de esquiva durante a segunda onda e tempo para vencer usando apenas bombas. Dispositivo móvel físico e uma partida humana integral permanecem pendentes.
