# TIFFs piramidais

## Por que

Um TIFF comum guarda a página como uma imagem única. Para mostrar um trecho com zoom, o servidor precisa ler a imagem inteira. O TIFF piramidal guarda a mesma página em várias resoluções, da completa à menor, como os andares de uma pirâmide. Cada resolução é dividida em blocos (*tiles*). Assim, o Cantaloupe lê só os blocos que aparecem na tela.

Em um teste de 4/11/2026, com uma medição de cada:

| Pedido IIIF | TIFF comum | TIFF piramidal |
|---|---|---|
| página inteira, 400 px | 644 ms | 47 ms |
| recorte de 512 × 512 px | 101 ms | 35 ms |

## Política

Os piramidais são derivados apenas para exibição. A fonte continua sendo `tiffs_recortados`, e qualquer piramidal pode ser gerado de novo a partir dela. A conversão não altera os arquivos de entrada e grava em outra pasta.

## Método

`scripts/converter-piramidal.ps1` executa, para cada TIFF:

```
vips tiffsave entrada.tif saida.tif --tile --pyramid --tile-width 512 --tile-height 512 --compression deflate
```

- `--tile`, com blocos de 512 × 512 px;
- `--pyramid`, que grava as resoluções reduzidas;
- `--compression deflate`, que é sem perdas: a resolução completa tem os mesmos pixels do recorte.

Um piramidal só é refeito quando o recorte de entrada é mais novo que ele. Por isso, rodar o script de novo depois de corrigir alguns recortes converte apenas essas páginas. `-Excluir lista.txt` ignora as páginas listadas.

## Limites

As resoluções reduzidas são calculadas pela libvips. O arquivo fica cerca de 55% maior que o recorte: 15,7 GB contra 10,1 GB nas 696 páginas.

## Resultados

Pasta `tiffs_piramidais/`, com 696 arquivos. Em 4/12/2026, a pasta tinha os 696 piramidais, nenhum mais antigo que o recorte correspondente.

## Reprodução

Requisito: libvips 8.18.7.

```powershell
powershell -ExecutionPolicy Bypass -File scripts\converter-piramidal.ps1 -Entrada C:\oPovo\tiffs_recortados -Saida C:\oPovo\tiffs_piramidais
```
