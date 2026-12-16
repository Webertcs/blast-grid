# BLAST GRID 2.1.1 — verificações de integração

Com o projeto já importado e o editor Godot 4.7 aberto, cole o bloco no PowerShell na raiz do repositório. Se houver várias versões abertas, defina $exe com o caminho da versão correta. A execução é headless e não precisa de módulos adicionais. Cada rodada usa uma pasta nova em .godot/qa e restaura as variáveis de ambiente ao terminar.

```powershell
$exe = (Get-Process Godot_v4.7* | Select-Object -First 1).Path
$project = (Get-Location).Path
$sandbox = Join-Path $project ('.godot\qa\' + [guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $sandbox -Force | Out-Null
$saved = @{}
try {
    foreach ($key in 'APPDATA','LOCALAPPDATA','TEMP','TMP') {
        $saved[$key] = [Environment]::GetEnvironmentVariable($key)
        [Environment]::SetEnvironmentVariable($key, $sandbox)
    }
    $log = Join-Path $sandbox 'verify.log'
    & $exe --headless --path $project --log-file $log --fixed-fps 60 --quit-after 1400 --script res://tests/verify.gd | Out-Host
    $code = $LASTEXITCODE
    $output = Get-Content -Raw -LiteralPath $log
    if ($code -ne 0 -or $output -notmatch 'QA COMPLETE: \d+ checks, 0 failures' -or $output -match 'SCRIPT ERROR:') {
        throw "Verification failed. See $log"
    }
    Write-Output "Verification log: $log"
} finally {
    foreach ($key in $saved.Keys) {
        [Environment]::SetEnvironmentVariable($key, $saved[$key])
    }
}

```

Confirme a linha QA COMPLETE com zero falhas e examine o log da rodada. O teste se recusa a gravar se user:// não apontar para uma pasta isolada em .godot/qa ou se a pasta já tiver um salvamento. O teste simula eventos, posiciona o personagem e injeta zonas de dano para verificar as regras em cenas reais. Não mede FPS, aparência, qualidade de áudio ou ergonomia em hardware móvel.

## Navegação dos robôs

Para repetir as quatro rodadas, insira o bloco a seguir dentro do try acima, após a verificação do log de integração. O primeiro argumento após -- define os quadros por setor e o segundo define a semente. A duração simulada é de 180 segundos por setor a 60 Hz.

```powershell
foreach ($seed in 42,81,456,789) {
    $nav = Join-Path $sandbox "navigation-$seed.log"
    & $exe --headless --path $project --log-file $nav --fixed-fps 60 --quit-after 23000 --script res://tests/navigation.gd -- 10800 $seed | Out-Host
    $code = $LASTEXITCODE
    $result = Get-Content -Raw -LiteralPath $nav
    if ($code -ne 0 -or $result -notmatch 'CHECKS \d+ FAILURES 0' -or $result -match 'SCRIPT ERROR:') {
        throw "Navigation verification failed. See $nav"
    }
}
```

A amostra longa mantém todos os robôs comuns e suas colisões. ASH fica fora da arena e os ataques são desativados para que a preparação dos disparos não conte como travamento. Cada robô deve sair de um raio de 0,22 unidade antes de 90 quadros consecutivos. Os testes dirigidos depois de cada amostra exercitam passagem estreita, encontro frontal, centro ocupado, rota inválida, destruição de caixa e perseguição pelo Hunter e pelo Colossus. A preparação de cada cenário posiciona os atores antes de medir o deslocamento.
