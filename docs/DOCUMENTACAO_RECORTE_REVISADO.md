# Recorte revisado das 696 páginas

## Política

Uma página equivale a um arquivo, `OPOVO_001` a `OPOVO_696`, na ordem aprovada pela pesquisadora. Nenhuma página é agrupada, eliminada ou reordenada, e as páginas em branco permanecem.

Os TIFFs da pipeline (`05_RECORTE_COMPLETO_01/01_tiffs`) são a fonte e nunca são alterados. Cada recorte gera um TIFF novo em outra pasta. O programa recusa usar a mesma pasta como entrada e saída.

Todas as 696 páginas passaram por revisão visual. O recorte final de cada uma foi marcado ou conferido por uma pessoa.

## Ponto de partida

A pipeline produziu 696 TIFFs: 581 com recorte automático candidato e 115 com a fotografia inteira, listadas para recorte manual. Antes de qualquer trabalho, os 696 arquivos baixados foram comparados ao `relatorios/recortes.csv` por SHA-256 com `scripts/verificar-hashes.ps1`. Os 696 eram idênticos.

## Método

O recorte é marcado no navegador, sobre uma miniatura com 800 px de altura, e depois aplicado à imagem em resolução completa. A miniatura serve só para marcar. Os pixels entregues sempre vêm do TIFF completo.

**Ferramenta: `ferramentas/revisar.html`**

A primeira rodada de recortes manuais (115 páginas, em 3/12/2026) usou uma ferramenta anterior, `recorte.html`. Ela foi substituída pela `revisar.html` e retirada do repositório, mas continua no histórico do Git (commit `63cb1a1`).

- `revisar.html`: ferramenta de revisão e recorte, uma página por vez.
  - O **painel esquerdo** mostra a página como ela está no site, pedida ao Cantaloupe pelo IIIF (`!1600,1600`). Um clique ou a tecla `Z` abre a resolução máxima.
  - O **painel direito** é o editor. O retângulo pode ser movido e ajustado pelas bordas e cantos. Também há grade, desfazer (`Ctrl+Z`) e rotação em passos de 0,1° (`Q` e `E`).
  - **Classificação:** `1` OK, `2` Refazer recorte, `3` Pegar do original, `4` Dúvida. Há também um campo de observação.
  - **Filtros:** separam as páginas não revisadas, as que faltam marcar, aplicar ou conferir, e as classificadas como OK.
  - A etapa de cada página é calculada comparando o recorte marcado com o `estado_recortes.json` da pasta de saída.
  - As marcações ficam no `localStorage` do navegador e são exportadas em dois arquivos:
    - `recortes.csv`, com as colunas `arquivo,x,y,largura,altura,miniatura_largura,miniatura_altura,torta,nao_recortar,angulo,fonte`;
    - `revisao.csv`, com as colunas `arquivo,situacao,recorte_manual,observacao`.

**Aplicação: `scripts/aplicar-recortes.ps1`**

1. Converte as coordenadas da miniatura para a escala da imagem completa.
2. Se houver ângulo, gira a imagem inteira em torno do centro com `vips rotate` e interpolação bicúbica. Ângulos negativos são convertidos no equivalente positivo (−2,7° = 357,3°), porque a libvips no Windows interpreta o sinal de menos como uma opção do comando.
3. Recorta com `vips extract_area` e grava em TIFF LZW, que é sem perdas.
4. Acrescenta uma linha ao `registro_recortes.csv` e guarda os parâmetros no `estado_recortes.json`.

Quando o recorte de uma página muda, só o TIFF dela é refeito. As outras páginas são puladas. Essa é uma diferença em relação à pipeline da professora, que recusa qualquer saída existente. Aqui a revisão é iterativa: a mesma página pode ser corrigida várias vezes. O registro guarda todas as versões, e a última linha de cada página é a que vale.

## Limites

- O recorte é retangular. Não há correção de perspectiva, curvatura, cor, contraste ou nitidez.
- **Sem rotação**, o recorte só copia os pixels da área escolhida, sem reamostrar.
- **Com rotação**, a imagem é reamostrada por interpolação bicúbica, o que altera levemente os pixels. Foram giradas 87 páginas, com no máximo 3,2°.
- A posição do recorte tem a precisão da miniatura: 1 px da miniatura equivale a 5 a 7 px da imagem completa. Por isso o recorte usa uma pequena margem.

## Resultados

Pasta `tiffs_recortados/`, com 696 TIFFs LZW, mais:

- `registro_recortes.csv`, com as colunas `arquivo,esquerda,topo,largura,altura,largura_original,altura_original,torta,data,angulo,fonte`. Em 5/12/2026, continha 981 linhas para as 696 páginas: 228 páginas foram recortadas mais de uma vez durante a revisão.
- `estado_recortes.json`, com o último recorte aplicado a cada página.

Em 4/12/2026, a conferência visual final no painel esquerdo, com o Cantaloupe reiniciado, não encontrou nenhuma página a refazer.

## Reprodução

Requisitos: Windows PowerShell e libvips 8.18.7 (`vips` e `vipsheader` no PATH).

```powershell
powershell -ExecutionPolicy Bypass -File scripts\verificar-hashes.ps1 -Pasta C:\oPovo\tiffs_originais
powershell -ExecutionPolicy Bypass -File scripts\aplicar-recortes.ps1 -Csv $HOME\Downloads\recortes.csv -Originais C:\oPovo\tiffs_originais\01_tiffs -Camera C:\oPovo\originais_para_recortar -Saida C:\oPovo\tiffs_recortados
```

`-Camera` só é necessário para as páginas recortadas da foto original. Ver [Fotos originais](DOCUMENTACAO_ORIGINAIS.md). `-Sobrescrever` refaz todas as páginas, mesmo sem mudança.

As miniaturas usadas pela ferramenta foram geradas com:

```powershell
vips thumbnail C:\oPovo\tiffs_originais\01_tiffs\OPOVO_001.tif C:\oPovo\miniaturas\OPOVO_001.jpg 2000 --height 800
```

A ferramenta é servida localmente por `jwebserver -p 8000 -d C:\oPovo`, em `http://localhost:8000/o-povo-digital/ferramentas/revisar.html`. O Cantaloupe precisa estar ligado.
