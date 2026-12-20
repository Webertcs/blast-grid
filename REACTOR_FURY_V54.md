# Blast Grid V5.4 — Reactor Fury

## Instalação local

Mantenha os pacotes de origem com as licenças. Na raiz do projeto execute com Python 3.12 ou superior, sem dependências adicionais.

```powershell
python tools/install_reactor_audio.py "D:\DESENVOLVIMENTO\SFX_TESTES"
```

O instalador percorre as subpastas e copia somente os 14 WAVs listados no script e os três contratos para `assets/reactor_audio_local/`. Regrava os cabeçalhos PCM para leitura em tempo de execução. O Git ignora o diretório inteiro. O arquivo .gdignore impede a importação no editor. Instale a cópia licenciada de ARCFLUX em `addons/arcflux_fx/`, também ignorada. Não force a inclusão desses diretórios no Git.

Qvantor / Chisper usa CC0 1.0. Mech Garage SFX de Blackcat Forge permite integração em projeto empacotado e proíbe redistribuição avulsa, Content ID e treinamento de modelos. Shapeforms Audio Free Sounds exige integração em obra finalizada. Consulte os contratos locais completos. Não distribua o banco, mesmo editado.

## Antes da exportação comercial

O carregamento de WAVs desta versão serve à homologação local. A seção 3 de Shapeforms exige medidas razoáveis para impedir a extração ou separação dos arquivos pelo usuário final. Integre os sons ao executável com proteção contra extração ou use um contêiner de áudio protegido. Adapte o carregador, exclua originais, cópias e arquivos de importação soltos e verifique o pacote final. Não presuma que um PCK comum ou o .gitignore oferecem essa proteção. Confira também os termos de distribuição do ARCFLUX. A proteção de exportação não foi implementada nesta versão.

## Homologação

- Em `scenes/levels/hexapod_duel.tscn`, observe a troca de azul para âmbar em 20 pontos e vermelho em 10. Confira os passos, escudo, faíscas, fumaça e alarme com a música ativa.
- Sky Strike marca até quatro ou seis células por 1,25 s. Saia pela célula vizinha e confira a descarga de 0,58 s. Plasma Orb segue uma direção fixa a 7 ou 9 unidades/s. Compare esquiva lateral e cobertura.
- Railgun trava a linha por 1,52 s no Meltdown. Confira a cobertura, o impacto e a janela de contra-ataque de 1,65 s. A recarga base de 16 s cai até 11,2 s com o calor.
- Em `scenes/levels/reactor_core_05.tscn`, confira a transição natural após eliminar os inimigos. Repita nos dois níveis gráficos. Observe legibilidade das combinações com minas e volume relativo das sete vozes 3D.
- Para o teste curto execute o Godot instalado com `--headless --quit-after 80 --script tests/fury54.gd`. Use APPDATA temporário em `.godot/qa/fury` no Windows para isolar configurações. O teste requer o banco completo ou a variável BLAST_GRID_NO_REACTOR_AUDIO=1. Use BG_LOW=1 para qualidade reduzida e BLAST_GRID_NO_ARCFLUX=1 para efeitos alternativos. Verifique FURY PASS. O teste força a entrada do chefe na segunda cena e não simula a fase inteira.
