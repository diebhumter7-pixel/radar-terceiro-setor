# Radar Terceiro Setor

Ferramentas em R para mapear organizações da sociedade civil, empresas
apoiadoras potenciais e oportunidades públicas, começando pela Região
Metropolitana de Belo Horizonte (RMBH). As coletas e os resultados ficam no
notebook local; nada é publicado ou enviado automaticamente.

Consulte [docs/PLANO.md](docs/PLANO.md) para status e pendências e
[docs/FONTES.md](docs/FONTES.md) para fontes, campos e limitações. Os códigos e
layouts oficiais devem ser conferidos novamente antes de cada nova competência.

## Preparação local

Instale R e os pacotes usados pelos scripts:

```r
install.packages(c("readr", "jsonlite"))
```

Baixe somente dos endereços oficiais listados em `docs/FONTES.md`. Os CSVs
brutos devem ficar sob `data/brutos/` e não são enviados ao Git. A base de
Estabelecimentos pode ter várias partes; mantenha cada tabela em uma única
competência selecionada. Os scripts leem ZIPs sem extraí-los e processam em
lotes. Confirme os cabeçalhos, a codificação, a competência e o
formato da tabela municipal na página da Receita antes da primeira execução
**[CONFERIR]**.

## Fase 2: organizações da RMBH e base de empresas

Na raiz do repositório, rode:

```sh
Rscript R/gerar_base_rmbh.R \
  --estabelecimentos data/brutos/estabelecimentos \
  --empresas data/brutos/empresas \
  --municipios-rfb data/brutos/municipios/municipios.zip \
  --uf MG \
  --saida data/entidades_rmbh.csv \
  --saida-apoiadores data/empresas_apoiadoras_rmbh.csv \
  --saida-contatos data/contatos_cnpj_rmbh.csv \
  --simples data/brutos/simples
```

`--saida-apoiadores` e `--simples` são opcionais em conjunto; sem eles, o script
gera apenas a base do terceiro setor. `--saida-contatos` gera a tabela
separada de contatos cadastrais, se fornecido. A lista padrão usa os 34 municípios
configurados em `data/municipios_rmbh.csv`. Para outra área, passe
`--municipios NOME1,NOME2`; `--municipios todos --uf MG` seleciona todos os
municípios da UF. A base de apoiadores exclui Empresário Individual, EIRELI e
cadastros com opção MEI marcada no arquivo Simples. A regra é conservadora:
confirme se as naturezas jurídicas e o indicador MEI correspondem ao layout da
competência baixada **[CONFERIR]**.

Por padrão, as bases não incluem contatos. Para gerar uma tabela separada com
telefone e e-mail cadastrados nos estabelecimentos da Receita, acrescente
`--saida-contatos data/contatos_cnpj_rmbh.csv` ao comando. Ela inclui as OSCs e,
se `--saida-apoiadores` e `--simples` também forem usados, as empresas
potenciais. Os campos são cadastrais e **não verificados como canais
institucionais**; confirme antes de qualquer uso. O arquivo é ignorado pelo Git.
O Mapa das OSCs não disponibiliza contatos em arquivo consolidado para evitar
spam/propaganda; o Radar não raspa esses contatos em massa. Para registrar
canais institucionais confirmados individualmente, use
`data/contatos_institucionais_template.csv`. Nenhum e-mail ou mensagem é enviado.
Intermediários retomáveis ficam em `data/.cache/`; se trocar os arquivos-fonte,
remova esse cache local antes de processar novamente.

## Fase 3: pontuação de apoiadores

Copie `data/cnaes_prioritarios_template.csv` para
`data/cnaes_prioritarios.csv` e preencha com os CNAEs que a associação considera
relevantes. O template começa vazio de propósito: não há dados sobre a missão da
associação para justificar uma lista pronta. Quando houver uma tabela oficial de
fornecedores com contratos PNCP, salve-a localmente como
`data/contratos_fornecedores.csv`; deve conter as colunas `cnpj`, `fonte` e
`data_coleta`, sem dados de pessoas físicas. A extração automática de CNPJs
fornecedores ainda está pendente de validação do endpoint/campo oficial; não
preencha essa lista por inferência.

```sh
Rscript R/score_apoiadores.R \
  --base data/empresas_apoiadoras_rmbh.csv \
  --cnaes data/cnaes_prioritarios.csv \
  --municipios data/municipios_rmbh.csv \
  --saida data/apoiadores_priorizados.csv
```

A pontuação soma situação ativa (20), porte (até 25), CNAE prioritário (30),
localidade (15) e evidência de contrato (10). Os pesos e as limitações estão em
`docs/PLANO.md`; pontuação não representa intenção de doar. Se não houver lista
de CNAEs ou dados de contratos verificados, a saída sinaliza a ausência e não
atribui esses pontos. Informe `--contratos data/contratos_fornecedores.csv`
somente depois de preencher esse arquivo com dados verificados.

Para produzir o arquivo de contratos a partir da API oficial, consulte um
período curto por vez e só depois passe o resultado à pontuação:

```sh
Rscript R/consultar_contratos_pncp.R \
  --base data/empresas_apoiadoras_rmbh.csv \
  --data-inicial 2026-11-01 \
  --data-final 2026-11-30 \
  --saida data/contratos_fornecedores.csv
```

O script cruza `niFornecedor` com os CNPJs da base local e consulta os detalhes
dos contratos candidatos para confirmar `tipoPessoa = PJ` e o mesmo CNPJ antes
de gravar. Assim, CPFs e identificadores estrangeiros não são exportados. A
rotina para com erro se os campos necessários não estiverem presentes. A API
lista contratos de órgãos do país; o script consulta uma data por vez e não há
quota/SLA confirmados, então use um intervalo curto. As partições filtradas ficam em
`data/.cache/pncp-contratos`; use `--reconsultar sim` para atualizá-las.

## Fase 4: oportunidades públicas

Copie `data/palavras_chave_template.csv` para `data/palavras_chave.csv` e
revise os termos sugeridos com a associação; eles foram derivados das
informações públicas registradas em `docs/FONTES.md` e podem gerar resultados
irrelevantes. Acrescente termos confirmados das atividades e dos projetos.
Consulte no OpenAPI do PNCP os códigos de modalidade atuais e
informe-os em `--modalidades`. Exemplo de consulta por uma semana e por UF:

```sh
Rscript R/consultar_oportunidades_pncp.R \
  --data-inicial 2026-12-01 \
  --data-final 2026-12-07 \
  --modalidades CODIGOS \
  --uf MG \
  --saida data/oportunidades_pncp.csv
```

Para restringir a um município, use `--municipio-ibge CODIGO`; para vários,
use `--municipios-ibge CODIGO1,CODIGO2`. Confirme os códigos IBGE antes de
executar. Para atualizar em vez de reutilizar o cache, inclua
`--reconsultar sim`.

O script pagina pela API oficial, mantém cache local e filtra os objetos pelas
palavras-chave; oportunidades com prazo vencido são excluídas. O PNCP cobre
contratações públicas, não todos os editais de fomento ou parcerias com OSCs.
Chamamentos e programas de transferência também devem ser pesquisados no
Transferegov, no Diário Oficial e nos portais dos órgãos federais, estaduais e
municipais. A cobertura nunca é completa: cada registro deve trazer fonte,
data da consulta, prazo e categoria (fomento/parceria ou contratação). O PNCP
não oferece filtro por CNAE nessa consulta: CNAE é usado na priorização de
empresas, não como classificação de edital. Confirme campos, modalidades e
termos de uso no OpenAPI **[CONFERIR]**. Editais e elegibilidade exigem revisão
humana.

## Fase 5: perfil e rascunhos

Copie `identidade/perfil-institucional_template.md` para
`identidade/perfil-institucional.md` e preencha apenas dados confirmados e
autorizados. Copie `identidade/perguntas-formulario_template.csv` para
`identidade/perguntas-formulario.csv`, configure as perguntas e o campo
correspondente, depois rode:

```sh
Rscript R/gerar_rascunho_formulario.R
```

O resultado `identidade/rascunho_formulario.md` é local, pode manter
`[PREENCHER]` e exige revisão humana. O script não envia formulários nem
mensagens.

## Fase 6: painel e rotina

Gere um painel HTML local com os arquivos existentes:

```sh
Rscript R/gerar_painel.R
```

O painel é gravado em `data/painel/index.html`, sem bibliotecas externas ou
hospedagem. A rotina local opcional com cron está descrita em
`docs/ROTINA_LOCAL.md`; ela não é instalada automaticamente.

## Estrutura

- `R/`: coleta, processamento, pontuação, rascunhos e painel.
- `data/`: configurações; dados brutos, cache e resultados locais são ignorados pelo Git.
- `docs/`: plano, fontes e rotina local.
- `identidade/`: perfil institucional e mapeamento de perguntas.
- `tests/`: testes locais das funções de pontuação.
