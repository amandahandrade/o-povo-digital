# Gera um manifesto IIIF 3 com todos os TIFFs de uma pasta, em ordem de nome.
# Cada TIFF vira um canvas com a largura e a altura reais da imagem.
# Uso:
#   powershell -ExecutionPolicy Bypass -File scripts\gerar-manifesto.ps1 -Pasta C:\oPovo\tiffs_piramidais -Saida site\manifesto.json

param(
    [Parameter(Mandatory = $true)][string]$Pasta,
    [Parameter(Mandatory = $true)][string]$Saida,
    [string]$Base = 'http://localhost:8000',
    [string]$Iiif = 'http://localhost:8182/iiif/3',
    [string]$Titulo = 'O Povo (1838-1840) - versao de estudo'
)

if (-not (Get-Command vipsheader -ErrorAction SilentlyContinue)) {
    Write-Host "Erro: o comando 'vipsheader' nao foi encontrado."
    exit 1
}

$arquivos = Get-ChildItem -Path $Pasta -File | Where-Object { $_.Extension -match '^\.tiff?$' } | Sort-Object Name
$itens = New-Object System.Collections.ArrayList
$k = 0

foreach ($a in $arquivos) {
    $k++
    $W = [int](& vipsheader -f width $a.FullName)
    $H = [int](& vipsheader -f height $a.FullName)
    if ($W -le 0 -or $H -le 0) { Write-Host "pulando (tamanho invalido): $($a.Name)"; continue }
    $canvas = "$Base/canvas/$k"
    $servico = "$Iiif/$($a.Name)"
    $item = [ordered]@{
        id     = $canvas
        type   = 'Canvas'
        label  = [ordered]@{ 'pt-br' = @($a.BaseName) }
        width  = $W
        height = $H
        items  = @(
            [ordered]@{
                id    = "$canvas/pagina"
                type  = 'AnnotationPage'
                items = @(
                    [ordered]@{
                        id         = "$canvas/imagem"
                        type       = 'Annotation'
                        motivation = 'painting'
                        target     = $canvas
                        body       = [ordered]@{
                            id      = "$servico/full/max/0/default.jpg"
                            type    = 'Image'
                            format  = 'image/jpeg'
                            width   = $W
                            height  = $H
                            service = @(
                                [ordered]@{ id = $servico; type = 'ImageService3'; profile = 'level2' }
                            )
                        }
                    }
                )
            }
        )
    }
    [void]$itens.Add($item)
    Write-Host "[$k/$($arquivos.Count)] $($a.Name) ($W x $H)"
}

$manifesto = [ordered]@{
    '@context' = 'http://iiif.io/api/presentation/3/context.json'
    id         = "$Base/manifesto.json"
    type       = 'Manifest'
    label      = [ordered]@{ 'pt-br' = @($Titulo) }
    items      = $itens
}

$json = $manifesto | ConvertTo-Json -Depth 20
$destino = [System.IO.Path]::GetFullPath($Saida)
[System.IO.File]::WriteAllText($destino, $json, (New-Object System.Text.UTF8Encoding $false))
Write-Host ""
Write-Host "Manifesto criado com $($itens.Count) paginas: $destino"
