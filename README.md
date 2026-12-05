# O Povo Digital

Edição digital acadêmica do jornal *O Povo* (1838–1840), desenvolvida com tecnologias de Humanidades Digitais.

O projeto cria um website para ler as páginas do jornal em alta resolução. Mais adiante, o site vai receber transcrições e dados estruturados.

## Equipe

- **Coordenação:** Profa. Dra. Carla Menegat (Docente de História do IFSul – Campus Gravataí)
- **Bolsista:** Amandah Andrade Silva (Discente do curso Superior de Tecnologia em Análise e Desenvolvimento de Sistemas – IFSul)

## Vínculo e período

Projeto de extensão do IFSul, com execução de setembro de 2026 a agosto de 2027.

## Estado atual

Atualização: 4 de dezembro de 2026.

- **Implementado e testado localmente:** 696 páginas recortadas e revisadas visualmente, convertidas em TIFF piramidal e exibidas no Mirador pelo Cantaloupe, com um manifesto IIIF de 696 páginas.
- **Pendente:** a página OPOVO_566 foi recortada do TIFF da pipeline porque a foto original da câmera não foi encontrada. Ela será refeita quando a foto chegar.
- **Planejado:** índice por número do jornal no Mirador, integração das transcrições em XML/TEI e publicação no servidor do IFSul.

## Arquitetura

- **Cantaloupe 5.0.8:** servidor de imagens IIIF. Lê os TIFFs piramidais de uma pasta local.
- **IIIF:** padrão usado para pedir imagens (Image API 3) e descrever a obra (Presentation API 3).
- **Manifesto IIIF:** arquivo `site/manifesto.json`. Diz ao visualizador quais páginas existem, em que ordem e onde está cada imagem.
- **Mirador 4.3.0:** visualizador com zoom e navegação entre páginas.
- **libvips 8.18.7:** biblioteca de linha de comando usada para recortar, girar e converter as imagens.
- **HTML, CSS e JavaScript:** o site e as ferramentas de revisão.
- **XML/TEI:** planejado para as transcrições.

## Sequência de trabalho

Este repositório continua a pipeline da professora (pasta `pipeline_opovo`, no OneDrive do projeto), que vai das fotografias até 696 TIFFs com recorte candidato.

1. Conferir os 696 TIFFs da pipeline por SHA-256.
2. Revisar cada página e corrigir o recorte quando necessário. Ver [Recorte revisado](docs/DOCUMENTACAO_RECORTE_REVISADO.md).
3. Quando o TIFF da pipeline não serve, recortar a partir da foto original da câmera. Ver [Fotos originais](docs/DOCUMENTACAO_ORIGINAIS.md).
4. Converter os recortes em TIFF piramidal. Ver [TIFFs piramidais](docs/DOCUMENTACAO_PIRAMIDAIS.md).
5. Gerar o manifesto IIIF e exibir no Mirador. Ver [Manifesto e visualização](docs/DOCUMENTACAO_MANIFESTO.md).

## Estrutura do repositório

```
ferramentas/   revisar.html, a ferramenta de revisão e recorte (roda no navegador, localmente)
scripts/       scripts PowerShell e Python da pipeline do site
site/          o site: index.html (Mirador) e manifesto.json
docs/          documentação de cada etapa, guia para rodar e devlog
```

## Documentação

- [Como rodar localmente](docs/como-rodar.md)
- [Recorte revisado](docs/DOCUMENTACAO_RECORTE_REVISADO.md)
- [Fotos originais da câmera](docs/DOCUMENTACAO_ORIGINAIS.md)
- [TIFFs piramidais](docs/DOCUMENTACAO_PIRAMIDAIS.md)
- [Manifesto e visualização](docs/DOCUMENTACAO_MANIFESTO.md)
- [Devlog](docs/devlog/README.md)

## Preservação

Nenhuma imagem fica neste repositório. O `.gitignore` bloqueia JPEG, TIFF e HEIC. Os scripts nunca alteram nem apagam os arquivos de entrada: cada etapa grava em uma pasta nova. As fotografias originais e os TIFFs ficam no OneDrive do projeto.
