# Radar Terceiro Setor

Projeto em R para localizar organizações da sociedade civil, apoiadores potenciais
e oportunidades públicas, começando pela Região Metropolitana de Belo Horizonte
(RMBH). Consulte [docs/PLANO.md](docs/PLANO.md) para decisões, pendências e
próximas fases, e [docs/FONTES.md](docs/FONTES.md) para as fontes e limitações.

## Fase 2: base de entidades da RMBH

O script `R/gerar_base_rmbh.R` filtra arquivos oficiais do Cadastro Nacional da
Pessoa Jurídica (CNPJ). A base da Receita é muito grande; por isso, baixe os
arquivos oficiais necessários para `data/brutos/` e mantenha-os localmente. O
script lê arquivos ZIP sem extraí-los, processa CSVs em lotes e mantém arquivos
intermediários em `data/.cache/` para retomar execuções. Arquivos brutos e cache
são ignorados pelo Git.

É necessário ter R e o pacote `readr` instalados:

```r
install.packages("readr")
```

Baixe da página oficial de dados abertos da Receita os arquivos de
Estabelecimentos, Empresas e a tabela de Municípios. Coloque os ZIPs de
Estabelecimentos em `data/brutos/estabelecimentos/`, os de Empresas em
`data/brutos/empresas/` e a tabela de Municípios (CSV ou ZIP com um CSV) em
`data/brutos/municipios/`. A tabela municipal deve conter um único arquivo de
dados, sem cabeçalho, com código de município usado pelo CNPJ e nome, nessa
ordem. **[CONFERIR]** a estrutura dos arquivos e a frequência mais recente na
página da Receita antes da primeira execução.

Na raiz do repositório, rode:

```sh
Rscript R/gerar_base_rmbh.R \
  --estabelecimentos data/brutos/estabelecimentos \
  --empresas data/brutos/empresas \
  --municipios-rfb data/brutos/municipios/municipios.zip \
  --uf MG \
  --saida data/entidades_rmbh.csv
```

`--municipios` aceita uma lista de nomes separados por vírgula e, sem esse
parâmetro, usa os 34 municípios da RMBH. Para processar uma UF inteira, use
`--municipios todos --uf MG`; rode uma UF por vez para limitar o trabalho. O
resultado contém somente dados cadastrais de pessoas jurídicas; não inclui
telefone, e-mail, endereço ou dados de sócios. A saída é substituída ao final de
cada execução. Se atualizar os arquivos de origem ou alterar a configuração
local, remova `data/.cache/` para reconstruir os intermediários.

## Estrutura

- `R/`: scripts de coleta e processamento.
- `data/`: configuração e resultados pequenos; dados brutos/cache não são versionados.
- `docs/`: plano, fases e documentação das fontes.
- `identidade/`: modelo editável do perfil institucional.
