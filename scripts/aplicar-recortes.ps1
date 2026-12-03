# Aplica nos TIFFs originais os recortes marcados na ferramenta recorte.html.
# Os originais nunca sao alterados: cada recorte vira um TIFF novo na pasta de saida.
# O recorte apenas copia os pixels da area escolhida, sem reamostrar a imagem.
# Uso:
#   powershell -ExecutionPolicy Bypass -File scripts\aplicar-recortes.ps1 -Csv C:\Users\amand\Downloads\recortes.csv -Originais C:\oPovo\tiffs_originais\01_tiffs -Saida C:\oPovo\tiffs_recortados

param(
    [Parameter(Mandatory = $true)][string]$Csv,
    [Parameter(Mandatory = $true)][string]$Originais,
    [Parameter(Mandatory = $true)][string]$Saida,
    [switch]$Sobrescrever
)

if (-not (Get-Command vips -ErrorAction SilentlyContinue) -or -not (Get-Command vipsheader -ErrorAction SilentlyContinue)) {
    Write-Host "Erro: os comandos 'vips' e 'vipsheader' precisam estar instalados."
    exit 1
}
if ((Resolve-Path $Originais).Path.TrimEnd('\') -eq [System.IO.Path]::GetFullPath($Saida).TrimEnd('\')) {
    Write-Host "Erro: a pasta de saida precisa ser diferente da pasta dos originais."
    exit 1
}

New-Item -ItemType Directory -Force -Path $Saida | Out-Null
$registro = Join-Path $Saida 'registro_recortes.csv'
if (-not (Test-Path $registro)) {
    'arquivo,esquerda,topo,largura,altura,largura_original,altura_original,torta,data' | Out-File -FilePath $registro -Encoding utf8
}

$linhas = Import-Csv -Path $Csv
$feitos = 0
$pulados = 0
$erros = @()

foreach ($l in $linhas) {
    if ($l.nao_recortar -eq 'sim' -or [string]::IsNullOrWhiteSpace($l.x)) {
        $pulados++
        continue
    }
    $origem = Join-Path $Originais ($l.arquivo + '.tif')
    $destino = Join-Path $Saida ($l.arquivo + '.tif')
    if (-not (Test-Path $origem)) { $erros += "$($l.arquivo): original nao encontrado"; continue }
    if ((Test-Path $destino) -and -not $Sobrescrever) {
        Write-Host "ja existe, pulando: $($l.arquivo)"
        $pulados++
        continue
    }

    $W = [int](& vipsheader -f width $origem)
    $H = [int](& vipsheader -f height $origem)
    if ($W -le 0 -or $H -le 0) { $erros += "$($l.arquivo): nao foi possivel ler o tamanho"; continue }
    $sx = $W / [double]$l.miniatura_largura
    $sy = $H / [double]$l.miniatura_altura

    $esq = [math]::Max(0, [math]::Floor([double]$l.x * $sx))
    $topo = [math]::Max(0, [math]::Floor([double]$l.y * $sy))
    $larg = [math]::Min($W - $esq, [math]::Ceiling([double]$l.largura * $sx))
    $alt = [math]::Min($H - $topo, [math]::Ceiling([double]$l.altura * $sy))

    Write-Host "recortando $($l.arquivo): $larg x $alt (original $W x $H)"
    & vips extract_area $origem ($destino + '[compression=lzw]') $esq $topo $larg $alt
    if ($LASTEXITCODE -ne 0) {
        $erros += "$($l.arquivo): erro no vips"
        if (Test-Path $destino) { Remove-Item $destino }
        continue
    }
    "$($l.arquivo),$esq,$topo,$larg,$alt,$W,$H,$($l.torta),$(Get-Date -Format s)" | Out-File -FilePath $registro -Encoding utf8 -Append
    $feitos++
}

Write-Host ""
Write-Host "Recortados: $feitos. Pulados: $pulados."
if ($erros.Count -gt 0) {
    Write-Host "Com erro:"
    $erros | ForEach-Object { Write-Host " - $_" }
}
