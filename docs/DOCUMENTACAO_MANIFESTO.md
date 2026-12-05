# Manifesto IIIF e visualização

## Como as peças se comunicam

1. O navegador abre `site/index.html`, que carrega o Mirador 4.3.0.
2. O Mirador lê `site/manifesto.json`. O manifesto lista as 696 páginas em ordem e informa onde está a imagem de cada uma.
3. Para cada página, o Mirador pede ao Cantaloupe só o tamanho e o trecho de que precisa. Exemplo: `http://localhost:8182/iiif/3/OPOVO_001.tif/full/!1600,1600/0/default.jpg`.
4. O Cantaloupe lê o TIFF piramidal em `tiffs_piramidais/` e responde com JPEG.

## Cantaloupe

Cantaloupe 5.0.8 em Java 25 (Temurin). O arquivo `cantaloupe.properties` não é versionado, porque pode conter senhas quando estiver no servidor. As linhas alteradas em relação ao modelo são:

```properties
source.static = FilesystemSource
FilesystemSource.lookup_strategy = BasicLookupStrategy
FilesystemSource.BasicLookupStrategy.path_prefix = C:/oPovo/tiffs_piramidais/
```

Depois de refazer imagens, reinicie o Cantaloupe e limpe as imagens em cache do navegador, para não ver versões antigas.

## Manifesto

`scripts/gerar-manifesto.ps1` gera um manifesto IIIF Presentation 3:

- um Canvas por TIFF, em ordem de nome (`OPOVO_001` a `OPOVO_696`), com rótulo igual ao nome do arquivo;
- largura e altura reais de cada imagem, lidas com `vipsheader`;
- cada imagem aponta para o serviço IIIF Image 3 do Cantaloupe (`ImageService3`, nível 2).

Endereços configuráveis:

- `-Base`: onde o site está publicado (padrão `http://localhost:8000`; local: `http://localhost:8001`);
- `-Iiif`: o endereço do Cantaloupe (padrão `http://localhost:8182/iiif/3`).

Na publicação, basta gerar de novo com os endereços do servidor.

**Resultado em 4/12/2026:** manifesto com 696 páginas, na ordem certa.

## Limites

- Os rótulos ainda são os nomes dos arquivos.
- Ainda não há divisão por número do jornal. A planilha `imagens_por_numero.csv` da professora será usada para criar esse índice.
- O manifesto ainda não tem metadados da obra, licença ou atribuição.

## Reprodução

```powershell
powershell -ExecutionPolicy Bypass -File scripts\gerar-manifesto.ps1 -Pasta C:\oPovo\tiffs_piramidais -Saida site\manifesto.json -Base http://localhost:8001
```

Para ligar tudo, ver [Como rodar localmente](como-rodar.md).
