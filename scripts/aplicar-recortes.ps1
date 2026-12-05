# Aplica nos TIFFs originais os recortes marcados na ferramenta recorte.html.
# Os originais nunca sao alterados: cada recorte vira um TIFF novo na pasta de saida.
# Se o recorte de uma imagem mudar no CSV, o TIFF dela e refeito; os demais sao pulados.
# O registro_recortes.csv acumula uma linha por recorte aplicado (a ultima de cada imagem vale).
# Sem rotacao, o recorte apenas copia os pixels da area escolhida, sem reamostrar.
# Com rotacao (coluna angulo), a imagem e girada com interpolacao bicubica antes do recorte.
# Linhas com fonte = original usam a foto da camera (pasta -Camera: OPOVO_xxx.tif ou .jpg) em vez do TIFF da pipeline;
# a foto JPG e endireitada pela orientacao EXIF (vips autorot) antes de girar e recortar.
# Uso:
#   powershell -ExecutionPolicy Bypass -File scripts\aplicar-recortes.ps1 -Csv C:\Users\amand\Downloads\recortes.csv -Originais C:\oPovo\tiffs_originais\01_tiffs -Camera C:\oPovo\originais_para_recortar -Saida C:\oPovo\tiffs_recortados

param(
    [Parameter(Mandatory = $true)][string]$Csv,
    [Parameter(Mandatory = $true)][string]$Originais,
    [Parameter(Mandatory = $true)][string]$Saida,
    [string]$Camera,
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
    'arquivo,esquerda,topo,largura,altura,largura_original,altura_original,torta,data,angulo,fonte' | Out-File -FilePath $registro -Encoding utf8
} else {
    $conteudo = @(Get-Content -Path $registro -Encoding UTF8)
    if ($conteudo.Count -gt 0 -and $conteudo[0] -notmatch 'angulo') { $conteudo[0] = $conteudo[0] + ',angulo' }
    if ($conteudo.Count -gt 0 -and $conteudo[0] -notmatch 'fonte') {
        $conteudo[0] = $conteudo[0] + ',fonte'
        $conteudo | Out-File -FilePath $registro -Encoding utf8
    }
}

# Guarda os parametros de cada recorte ja aplicado, para refazer so o que mudou.
$estadoArq = Join-Path $Saida 'estado_recortes.json'
$estado = @{}
if (Test-Path $estadoArq) {
    (Get-Content -Path $estadoArq -Raw -Encoding UTF8 | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $estado[$_.Name] = $_.Value }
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
    $fonteTipo = 'tiff'
    if ($l.PSObject.Properties.Name -contains 'fonte' -and $l.fonte -eq 'original') { $fonteTipo = 'original' }
    if ($fonteTipo -eq 'original') {
        if (-not $Camera) { $erros += "$($l.arquivo): recorte da foto original, mas falta o parametro -Camera"; continue }
        $origem = Join-Path $Camera ($l.arquivo + '.tif')
        if (-not (Test-Path $origem)) { $origem = Join-Path $Camera ($l.arquivo + '.jpg') }
    } else {
        $origem = Join-Path $Originais ($l.arquivo + '.tif')
    }
    $destino = Join-Path $Saida ($l.arquivo + '.tif')
    if (-not (Test-Path $origem)) { $erros += "$($l.arquivo): arquivo de origem nao encontrado ($fonteTipo)"; continue }
    # Angulo vem como texto com ponto decimal (ex.: 2.5); 0 ou vazio = sem rotacao.
    $angulo = '0.0'
    if ($l.PSObject.Properties.Name -contains 'angulo' -and -not [string]::IsNullOrWhiteSpace($l.angulo)) { $angulo = $l.angulo.Trim() }
    $chave = "$($l.x)|$($l.y)|$($l.largura)|$($l.altura)|$($l.miniatura_largura)|$($l.miniatura_altura)|$angulo"
    if ($fonteTipo -eq 'original') { $chave = $chave + '|original' }
    if ((Test-Path $destino) -and -not $Sobrescrever) {
        if ($estado[$l.arquivo] -eq $chave) {
            Write-Host "sem mudanca, pulando: $($l.arquivo)"
            $pulados++
            continue
        }
        Write-Host "recorte novo ou alterado: $($l.arquivo)"
    }

    # Foto JPG da camera: aplica a orientacao EXIF (fica em pe, como a miniatura).
    $base = $origem
    $tempBase = $null
    if ($origem -match '\.jpe?g$') {
        $tempBase = Join-Path $env:TEMP ($l.arquivo + '_em_pe.v')
        & vips autorot $origem $tempBase
        if ($LASTEXITCODE -ne 0) { $erros += "$($l.arquivo): erro ao endireitar a foto"; continue }
        $base = $tempBase
    }
    $origem = $base

    $W = [int](& vipsheader -f width $origem)
    $H = [int](& vipsheader -f height $origem)
    if ($W -le 0 -or $H -le 0) { $erros += "$($l.arquivo): nao foi possivel ler o tamanho"; continue }
    $sx = $W / [double]$l.miniatura_largura
    $sy = $H / [double]$l.miniatura_altura

    $girar = [double]::Parse($angulo, [System.Globalization.CultureInfo]::InvariantCulture) -ne 0

    $fonte = $origem
    $temp = $null
    if ($girar) {
        # Gira a imagem inteira, igual a ferramenta: em torno do centro, sentido horario.
        $temp = Join-Path $env:TEMP ($l.arquivo + '_girada.v')
        # Angulos negativos viram o equivalente positivo (ex.: -2.7 = 357.3),
        # porque o vips confunde numeros com sinal de menos com opcoes do comando.
        $valor = [double]::Parse($angulo, [System.Globalization.CultureInfo]::InvariantCulture)
        if ($valor -lt 0) { $valor = $valor + 360 }
        $anguloVips = $valor.ToString('0.0##', [System.Globalization.CultureInfo]::InvariantCulture)
        & vips rotate $origem $temp $anguloVips --interpolate bicubic
        if ($LASTEXITCODE -ne 0) { $erros += "$($l.arquivo): erro ao girar"; if (Test-Path $temp) { Remove-Item $temp }; if ($tempBase -and (Test-Path $tempBase)) { Remove-Item $tempBase }; continue }
        $fonte = $temp
    }
    $FW = [int](& vipsheader -f width $fonte)
    $FH = [int](& vipsheader -f height $fonte)

    $esq = [math]::Max(0, [math]::Floor([double]$l.x * $sx))
    $topo = [math]::Max(0, [math]::Floor([double]$l.y * $sy))
    $larg = [math]::Min($FW - $esq, [math]::Ceiling([double]$l.largura * $sx))
    $alt = [math]::Min($FH - $topo, [math]::Ceiling([double]$l.altura * $sy))

    $info = ''
    if ($girar) { $info = ", girada $angulo graus" }
    Write-Host "recortando $($l.arquivo): $larg x $alt (original $W x $H$info)"
    & vips extract_area $fonte ($destino + '[compression=lzw]') $esq $topo $larg $alt
    $falhou = $LASTEXITCODE -ne 0
    if ($temp -and (Test-Path $temp)) { Remove-Item $temp }
    if ($tempBase -and (Test-Path $tempBase)) { Remove-Item $tempBase }
    if ($falhou) {
        $erros += "$($l.arquivo): erro no vips"
        if (Test-Path $destino) { Remove-Item $destino }
        continue
    }
    "$($l.arquivo),$esq,$topo,$larg,$alt,$W,$H,$($l.torta),$(Get-Date -Format s),$angulo,$fonteTipo" | Out-File -FilePath $registro -Encoding utf8 -Append
    $estado[$l.arquivo] = $chave
    $feitos++
}

$estado | ConvertTo-Json | Out-File -FilePath $estadoArq -Encoding utf8

Write-Host ""
Write-Host "Recortados: $feitos. Pulados: $pulados."
if ($erros.Count -gt 0) {
    Write-Host "Com erro:"
    $erros | ForEach-Object { Write-Host " - $_" }
}
