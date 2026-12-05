# Encontra, entre as fotos da camera, a foto de origem de cada pagina a refazer.
# Compara o SHA-256 de cada foto com o sha256_fonte registrado pela pipeline (recortes.csv).
# Copia cada foto encontrada para a pasta de saida com o nome da pagina (ex.: OPOVO_016.heic).
# As fotos da camera nunca sao alteradas.
# Uso:
#   powershell -ExecutionPolicy Bypass -File scripts\buscar-originais.ps1 -Relatorio C:\oPovo\tiffs_originais\relatorios\recortes.csv -Revisao $HOME\Downloads\revisao.csv -Fotos C:\oPovo\fotos_camera -Saida C:\oPovo\originais_para_recortar

param(
    [Parameter(Mandatory = $true)][string]$Relatorio,
    [Parameter(Mandatory = $true)][string]$Revisao,
    [Parameter(Mandatory = $true)][string]$Fotos,
    [Parameter(Mandatory = $true)][string]$Saida,
    [string]$Situacao = 'Pegar do original'
)

# 1. Paginas a refazer, segundo a revisao
$paginas = Import-Csv -Path $Revisao -Encoding UTF8 | Where-Object { $_.situacao -eq $Situacao } | ForEach-Object { $_.arquivo }
Write-Host "Paginas marcadas como '$Situacao': $($paginas.Count)"

# 2. Hash da foto de origem de cada pagina, segundo a pipeline
$procurados = @{}
foreach ($l in (Import-Csv -Path $Relatorio -Encoding UTF8)) {
    $nome = $l.arquivo.Split('.')[0]
    if ($paginas -contains $nome) { $procurados[$l.sha256_fonte.ToLower()] = $l.arquivo }
}

# 3. Calcula o hash de cada foto da camera e procura correspondencia
New-Item -ItemType Directory -Force -Path $Saida | Out-Null
$listaFotos = Get-ChildItem -Path $Fotos -File -Recurse | Where-Object { $_.Extension -match '^\.(jpe?g|heic|heif)$' }
$achados = @{}
$mapa = @('pagina,foto_camera,caminho')
$i = 0
foreach ($f in $listaFotos) {
    $i++
    Write-Progress -Activity 'Procurando fotos de origem' -Status "$i/$($listaFotos.Count) $($f.Name)" -PercentComplete (100 * $i / $listaFotos.Count)
    $h = (Get-FileHash -Path $f.FullName -Algorithm SHA256).Hash.ToLower()
    if ($procurados.ContainsKey($h) -and -not $achados.ContainsKey($h)) {
        $alvo = $procurados[$h]
        Copy-Item -Path $f.FullName -Destination (Join-Path $Saida $alvo)
        $achados[$h] = $f.Name
        $mapa += "$($alvo.Split('.')[0]),$($f.Name),$($f.FullName)"
        Write-Host "achada: $alvo = $($f.Name)"
    }
}
$mapa | Out-File -FilePath (Join-Path $Saida 'mapa_originais.csv') -Encoding utf8

Write-Host ""
Write-Host "Encontradas: $($achados.Count) de $($procurados.Count)."
$faltam = $procurados.Keys | Where-Object { -not $achados.ContainsKey($_) } | ForEach-Object { $procurados[$_] } | Sort-Object
if ($faltam) {
    Write-Host "Nao encontradas (pedir a professora):"
    $faltam | ForEach-Object { Write-Host " - $_" }
}
