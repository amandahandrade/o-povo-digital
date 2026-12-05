# Como rodar localmente

Este guia usa Windows e PowerShell.

## Requisitos

- Java 25 (Temurin), que também traz o comando `jwebserver`
- Cantaloupe 5.0.8 em `C:\oPovo\cantaloupe-5.0.8`
- libvips 8.18.7, com `vips` e `vipsheader` no PATH. Só é necessária para gerar imagens e manifesto.
- TIFFs piramidais em `C:\oPovo\tiffs_piramidais`
- Repositório em `C:\oPovo\o-povo-digital`

## Configuração do Cantaloupe

No arquivo `cantaloupe.properties`:

```properties
source.static = FilesystemSource
FilesystemSource.lookup_strategy = BasicLookupStrategy
FilesystemSource.BasicLookupStrategy.path_prefix = C:/oPovo/tiffs_piramidais/
```

## Ligar

Use um terminal para cada comando.

```powershell
# 1. Servidor de imagens (porta 8182)
cd C:\oPovo\cantaloupe-5.0.8
java "-Dcantaloupe.config=cantaloupe.properties" -Xmx1g -jar cantaloupe-5.0.8.jar
```

Na versão 5.0.8, esse terminal pode mostrar só `Loading config file`.

```powershell
# 2. Site com o Mirador (porta 8001)
jwebserver -p 8001 -d C:\oPovo\o-povo-digital\site
```

```powershell
# 3. Ferramentas de revisão (porta 8000). Só é necessário para revisar ou recortar.
jwebserver -p 8000 -d C:\oPovo
```

## Abrir

- Site: http://localhost:8001
- Teste do Cantaloupe: http://localhost:8182/iiif/3/OPOVO_001.tif/info.json
- Ferramenta de revisão: http://localhost:8000/o-povo-digital/ferramentas/revisar.html

## Atualizar as imagens depois de mudar recortes

```powershell
cd C:\oPovo\o-povo-digital
powershell -ExecutionPolicy Bypass -File scripts\aplicar-recortes.ps1 -Csv $HOME\Downloads\recortes.csv -Originais C:\oPovo\tiffs_originais\01_tiffs -Camera C:\oPovo\originais_para_recortar -Saida C:\oPovo\tiffs_recortados
powershell -ExecutionPolicy Bypass -File scripts\converter-piramidal.ps1 -Entrada C:\oPovo\tiffs_recortados -Saida C:\oPovo\tiffs_piramidais
powershell -ExecutionPolicy Bypass -File scripts\gerar-manifesto.ps1 -Pasta C:\oPovo\tiffs_piramidais -Saida site\manifesto.json -Base http://localhost:8001
```

Depois, reinicie o Cantaloupe.

## Desligar

Pressione `Ctrl+C` em cada terminal.
