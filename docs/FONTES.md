# Fontes de dados

Páginas oficiais consultadas em **2026-12-03**. Quando não há confirmação de
tamanho, frequência precisa ou licença específica, a pendência está marcada
**[CONFERIR]**. Registre a competência/versão e a data da coleta junto a cada
resultado.

## Cadastro Nacional da Pessoa Jurídica (CNPJ) — Receita Federal

- **URLs oficiais:** [página do CNPJ](https://www.gov.br/receitafederal/pt-br/assuntos/orientacao-tributaria/cadastros/cnpj),
  que direciona aos Dados Públicos do CNPJ; [repositório de dados abertos da
  Receita](https://www.gov.br/receitafederal/dados).
- **Formato e tamanho:** tabelas em arquivos CSV distribuídos em ZIP, separados
  por assunto e em múltiplas partes. O tamanho depende da competência e não foi
  confirmado nesta consulta; **[CONFERIR]** no catálogo antes de baixar.
- **Atualização:** periodicidade e competência mais recente **[CONFERIR]** no
  catálogo. Não presumir que todas as tabelas tenham a mesma data de referência.
- **Termos:** a Receita descreve os dados abertos como estruturados e em formatos
  não proprietários. Licença e condições específicas de reutilização/atribuição
  **[CONFERIR]** na página e nos arquivos.
- **Campos úteis:** Empresas: CNPJ básico, razão social, natureza jurídica, porte.
  Estabelecimentos: CNPJ completo, situação cadastral, data de início,
  município/UF e CNAE. Os arquivos também podem conter telefone, e-mail,
  endereço e quadro societário; estes campos não serão exportados pelo script.
- **Limites:** arquivos grandes, sem consulta unitária via API. A base pode
  incluir campos associados a pessoas físicas. O script processa CSVs em lotes e
  mantém cache local, mas o usuário baixa os arquivos oficiais.
- **Uso:** fonte cadastral primária da Fase 2. Layout, codificação e tabela de
  municípios precisam ser conferidos contra a competência baixada (**[CONFERIR]**).

## Portal Nacional de Contratações Públicas (PNCP)

- **URLs oficiais:** [portal PNCP](https://pncp.gov.br/), [documentação OpenAPI
  da API de consulta](https://pncp.gov.br/pncp-consulta/v3/api-docs) e
  [Manual de Integração](https://pncp.gov.br/manual/pt-br/latest/index.html).
- **Formato e tamanho:** API REST com respostas JSON paginadas. A documentação
  consultada permite até 500 registros por página em endpoints documentados; isso
  não representa quota de chamadas.
- **Atualização:** depende da publicação dos órgãos; não há intervalo único
  garantido para todos os registros.
- **Termos:** **[CONFERIR]** licença, política de acesso automatizado, autenticação
  e limites gerais antes de implementar consultas recorrentes.
- **Campos úteis:** contratação, contrato/empenho, ata e plano anual; órgão,
  objeto, datas, valor, localização, CNPJ pertinente e identificadores/links.
- **Limites:** não foi confirmada quota geral, SLA nem atualização garantida.
  Publicação depende do órgão e busca por palavra-chave exige avaliação humana.

## Mapa das Organizações da Sociedade Civil (OSCs) — IPEA

- **URLs oficiais:** [bases para download](https://mapaosc.ipea.gov.br/base-dados),
  [metodologia](https://mapaosc.ipea.gov.br/metodologia) e
  [documentação da API](https://mapaosc.ipea.gov.br/api/docs).
- **Formato e tamanho:** base principal em CSV, API REST/JSON e bases
  complementares em XLSX. A página indica, por exemplo, cerca de 82 MB para a
  base de áreas/subáreas; formato e tamanho da base principal **[CONFERIR]** na
  versão atual.
- **Atualização:** a página disponibiliza bases para download mensalmente; a
  metodologia descreve extração bienal. Data de referência da versão disponível
  **[CONFERIR]** antes de cada uso.
- **Termos:** **[CONFERIR]** licença específica e condições de atribuição para
  cada arquivo.
- **Campos úteis:** a base principal inclui OSCs ativas e já baixadas e
  identificadores cadastrais; projetos e áreas/subáreas estão em bases auxiliares.
  Conferir dicionário e cabeçalhos da versão baixada.
- **Limites:** fonte de apoio e classificação direcionada, não substitui a
  situação oficial atual do CNPJ. A presença na base pode não significar situação
  ativa na data da coleta.

## CNAE e natureza jurídica — IBGE/CONCLA e Receita Federal

- **URLs oficiais:** [downloads CONCLA](https://concla.ibge.gov.br/classificacoes/download-concla.html),
  [estrutura da natureza jurídica 2026](https://concla.ibge.gov.br/estrutura/natjur-estrutura/natureza-juridica-2026.html)
  e [repositório de dados da Receita](https://www.gov.br/receitafederal/dados).
- **Formato e tamanho:** tabelas oficiais para consulta/download; há versões em
  HTML, Excel e PDF conforme a classificação. **[CONFERIR]** formato e tamanho da
  tabela usada em cada execução.
- **Atualização:** as tabelas publicam versões identificadas; não foi confirmada
  periodicidade fixa. Registrar a versão escolhida.
- **Termos:** **[CONFERIR]** licença/termos específicos publicados junto à tabela.
- **Campos úteis:** código e descrição de CNAE e natureza jurídica. Códigos
  considerados inicialmente no script: 3069 (Fundação Privada), 3077 (Serviço
  Social Autônomo), 3220 (Organização Religiosa), 3239 (Comunidade Indígena),
  3301 (Organização Social), 3310 (OSCIP) e 3999 (Associação Privada).
  **[CONFERIR]** códigos e descrição na tabela vigente antes de interpretar os
  resultados. Natureza jurídica e CNAE são sinais auxiliares, não prova de que
  uma entidade se enquadra como OSC.
- **Limites:** CNAE/natureza jurídica não determinam, isoladamente, elegibilidade
  para parceria ou financiamento. O Mapa das OSC usa metodologia própria.

## Região Metropolitana de Belo Horizonte

- **Fonte da lista:** [Agência RMBH](https://www.agenciarmbh.mg.gov.br/), que
  informa a composição de 34 municípios. A lista em
  `data/municipios_rmbh.csv` é uma configuração inicial baseada nessa composição.
- **Limite:** não havia lista do Radar Comercial RMBH no clone desta issue.
  **[CONFERIR]** a composição vigente e o cruzamento dos nomes com os códigos
  municipais da Receita na primeira execução.
