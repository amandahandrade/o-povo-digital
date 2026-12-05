# Recorte a partir das fotos originais da câmera

## Política

Em algumas páginas, o TIFF da pipeline não servia como fonte para o recorte. Nesses casos, a página foi recortada da fotografia original da câmera, que mostra o livro aberto. As fotos originais nunca são alteradas: o trabalho usa cópias com o nome da página.

## Identificação das fotos

Na revisão, 77 páginas foram classificadas como **Pegar do original**. Para encontrar a foto de cada uma, `scripts/buscar-originais.ps1`:

1. lê no `revisao.csv` as páginas com essa classificação;
2. busca no `relatorios/recortes.csv` da pipeline o SHA-256 da foto de origem de cada página (coluna `sha256_fonte`);
3. calcula o SHA-256 de cada foto em `01_ORIGINAIS` (1.855 da página direita e 339 da esquerda) e procura as correspondências;
4. copia cada foto encontrada com o nome da página (por exemplo, `OPOVO_019.jpg`) e registra a correspondência em `mapa_originais.csv`, com as colunas `pagina,foto_camera,caminho`.

Como a busca é feita pelo hash, a correspondência é exata. A foto copiada é byte a byte a mesma que gerou o TIFF da pipeline.

**Resultado:** 75 de 77 fotos encontradas. As duas que faltavam não estão em `01_ORIGINAIS`:

- **OPOVO_068 (p. 54):** depois de nova avaliação, o recorte feito a partir do TIFF da pipeline foi considerado adequado e mantido.
- **OPOVO_566 (p. 552):** a professora enviou a foto em 5/12/2026, com o nome `20260917_164603453_iOS.heic`. O SHA-256 dela é diferente do registrado pela pipeline, provavelmente porque o arquivo foi exportado de novo ao ser compartilhado. Por isso, a correspondência foi confirmada visualmente: é a mesma página, com o mesmo texto da imagem anterior da 566. A foto foi copiada como `OPOVO_566.heic`, e o `mapa_originais.csv` registra o nome original.

## Fotos em HEIC

Das 76 fotos, 55 estão em JPEG e 21 em HEIC. A libvips distribuída para Windows não lê HEIC, porque não inclui o decodificador `libde265`. As 21 fotos HEIC foram convertidas para TIFF LZW com `scripts/converter-heic.py`:

- decodificação em RGB de 8 bits com pillow-heif, que já aplica a orientação gravada na foto;
- incorporação do perfil ICC da foto;
- gravação em TIFF LZW, sem perdas;
- verificação: o TIFF é reaberto e seus pixels são comparados aos da foto decodificada.

A pipeline da professora decodifica HEIC da mesma forma: RGB de 8 bits, com ICC incorporado. O arquivo HEIC continua preservado.

A conversão foi feita em um ambiente Linux com Python, porque o computador do projeto não tem Python instalado. As versões estão fixadas em `scripts/requirements-heic.txt`: Pillow 13.0.0, pillow-heif 1.9.0 (libheif 1.23.7, libde265 1.1.3) e numpy 2.5.3. Os 21 TIFFs foram copiados para `originais_para_recortar`, e os pixels foram conferidos depois da cópia.

## Recorte

A ferramenta `revisar.html` mostra a foto original no editor quando a página está classificada como **Pegar do original**. As miniaturas dessas fotos ficam em `miniaturas_originais/`. No `recortes.csv`, essas linhas têm `fonte = original`.

`aplicar-recortes.ps1`, com o parâmetro `-Camera`:

- usa `OPOVO_xxx.tif` ou `OPOVO_xxx.jpg` da pasta indicada;
- para JPEG, aplica antes a orientação EXIF com `vips autorot`, para a foto ficar em pé como na miniatura;
- depois gira e recorta como nas outras páginas. A coluna `fonte` do registro indica `original`.

**Resultado:** 76 páginas recortadas da foto original, 75 em 4/12/2026 e a OPOVO_566 em 5/12/2026. Todas ficaram em pé e foram conferidas visualmente.

## Reprodução

```powershell
powershell -ExecutionPolicy Bypass -File scripts\buscar-originais.ps1 -Relatorio C:\oPovo\tiffs_originais\relatorios\recortes.csv -Revisao $HOME\Downloads\revisao.csv -Fotos C:\oPovo\fotos_camera -Saida C:\oPovo\originais_para_recortar
```

```bash
python -m pip install -r scripts/requirements-heic.txt
python scripts/converter-heic.py --entrada <pasta com os .heic> --saida <pasta de saída>
```

```powershell
Get-ChildItem C:\oPovo\originais_para_recortar\* -Include *.jpg,*.tif | ForEach-Object { vips thumbnail $_.FullName "C:\oPovo\miniaturas_originais\$($_.BaseName).jpg" 2000 --height 800 }
```
