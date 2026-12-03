# Fontes de dados

Páginas oficiais consultadas em **2026-12-03**. Confira novamente URLs,
competência, layout, termos e limites antes de cada coleta. Onde não há
confirmação oficial suficiente, a pendência está marcada **[CONFERIR]**.

## Cadastro Nacional da Pessoa Jurídica (CNPJ) — Receita Federal

- **URLs oficiais:** [página do CNPJ](https://www.gov.br/receitafederal/pt-br/assuntos/orientacao-tributaria/cadastros/cnpj),
  [Repositório de Dados Abertos da Receita](https://www.gov.br/receitafederal/dados)
  e [metadados/layout CNPJ](https://www.gov.br/receitafederal/dados/cnpj-metadados.pdf).
- **Formato/tamanho:** arquivos CSV distribuídos em ZIP, separados por assunto e
  competência. Tamanho varia e não foi confirmado para a competência atual;
  confira o catálogo antes do download **[CONFERIR]**.
- **Atualização:** os arquivos são publicados por competência; periodicidade e
  última competência disponível devem ser conferidas no catálogo **[CONFERIR]**.
- **Termos:** o repositório da Receita descreve os formatos de dados abertos;
  termos específicos de reutilização/atribuição devem ser conferidos na fonte e
  nos arquivos **[CONFERIR]**.
- **Tabelas/campos úteis:** Estabelecimentos (CNPJ, situação, início de
  atividade, município/UF, CNAEs); Empresas (raiz CNPJ, razão social, natureza
  jurídica, porte); Simples (opção pelo Simples e pelo MEI). O layout e os nomes
  das colunas variam por versão e precisam ser conferidos **[CONFERIR]**.
- **Limites:** arquivos grandes, sem consulta unitária equivalente. Há dados de
  pessoas físicas em tabelas que este projeto não lê nem exporta. O código
  processa em lotes e mantém cache local. CNPJ é texto: a documentação oficial
  informa adoção de CNPJ alfanumérico para novas inscrições a partir de julho
  de 2026; suporte ao layout da competência baixada precisa de teste
  **[CONFERIR]**.
- **Contato cadastral:** a tabela Estabelecimentos contém telefone e correio
  eletrônico cadastrados. Esses campos não comprovam que o canal é institucional
  ou atual; o Radar não os exporta para prospecção em massa. Use apenas um canal
  institucional confirmado na página oficial da organização, guardando a URL e
  a data da verificação.
- **Uso no Radar:** fonte cadastral para organizações e empresas. O script lê
  Estabelecimentos/Empresas; a geração de apoiadores também exige Simples para
  excluir registros com opção MEI marcada.

## Portal Nacional de Contratações Públicas (PNCP)

- **URLs oficiais:** [portal PNCP](https://pncp.gov.br/),
  [OpenAPI da API de Consulta](https://pncp.gov.br/pncp-consulta/v3/api-docs) e
  [manuais oficiais](https://www.gov.br/pncp/pt-br/pncp/manuais).
- **Formato/tamanho:** API REST com respostas JSON paginadas. O OpenAPI permite
  páginas de até 500 registros nos endpoints consultados.
- **Atualização:** depende da publicação dos órgãos; não há intervalo único
  garantido.
- **Termos:** quota, SLA, limites globais de chamadas e política para consultas
  automatizadas não foram confirmados **[CONFERIR]**. Consultar em períodos
  pequenos e respeitar falhas/limites.
- **Campos úteis:** endpoint de publicação de contratações fornece registros
  consultáveis por data, modalidade, UF e município; o Radar extrai órgão,
  objeto, valor estimado, prazo e link quando os campos estão presentes.
- **Contratos/fornecedores:** `/api/consulta/v1/contratos` consulta contratos por
  período. O manual oficial descreve `niFornecedor` como identificador que pode
  ser CNPJ, CPF ou registro estrangeiro. O script consulta o detalhe oficial em
  `/pncp-api/v1/orgaos/{cnpj}/contratos/{ano}/{sequencial}` e verifica
  `tipoPessoa = PJ` antes de persistir um CNPJ coincidente com a base local. A
  resposta vigente das duas rotas ainda precisa ser validada **[CONFERIR]**.
- **Limites:** os códigos de modalidade e o formato exato de resposta precisam
  ser validados no OpenAPI imediatamente antes do uso **[CONFERIR]**. O endpoint
  usado não tem filtro de CNAE; a busca do Radar filtra texto do objeto. O
  cadastro público não substitui leitura de edital e verificação de elegibilidade.

## Mapa das Organizações da Sociedade Civil (OSCs) — IPEA

- **URLs oficiais:** [bases para download](https://mapaosc.ipea.gov.br/base-dados),
  [metodologia](https://mapaosc.ipea.gov.br/metodologia) e
  [documentação da API](https://mapaosc.ipea.gov.br/api/docs).
- **Formato/tamanho:** bases para download em CSV/XLSX e API REST/JSON; uma base
  complementar de áreas/subáreas foi indicada com cerca de 82 MB. Tamanho e
  formato da base principal atual **[CONFERIR]**.
- **Atualização:** a página disponibiliza bases periodicamente; frequência e
  data de referência da versão precisam ser confirmadas antes do cruzamento
  **[CONFERIR]**.
- **Termos:** licença e atribuição específicas por arquivo/API **[CONFERIR]**.
- **Campos úteis:** identificadores de OSC, situação, áreas, projetos e
  certificados, conforme a base.
- **Limites:** a metodologia e a data de referência podem diferir do cadastro
  atual da Receita. A base inclui organizações baixadas; não interpretar inclusão
  como situação ativa atual. Evitar campos pessoais.
- **Contatos:** a plataforma informa que não disponibiliza e-mail e telefone em
  arquivo único para evitar uso como spam ou propaganda; esses campos estão
  disponíveis por OSC na própria plataforma. O Radar não fará raspagem em massa.
  Fonte: [contato do Mapa das OSCs](https://mapaosc.ipea.gov.br/contato).

## Programas e oportunidades de fomento — Transferegov.br

- **Fonte oficial:** [Transferegov.br](https://www.gov.br/transferegov/pt-br),
  incluindo a [consulta de programas](https://cadastro.transferegov.sistema.gov.br/ep-atos-prep-web/atos-prep/programa/consulta)
  e a [documentação da API de dados abertos](https://api-publica.transferegov.gestao.gov.br/discricionarias/docs).
- **Uso no Radar:** identificar programas e transferências federais que possam
  se relacionar a propostas de OSCs. Registrar órgão, instrumento, situação,
  período e URL do edital/programa.
- **Limites:** a API documenta dados de transferências discricionárias e legais,
  mas não é uma lista completa de editais abertos; programa disponível não
  significa edital aberto nem elegibilidade. Os endpoints, filtros e termos
  devem ser conferidos antes de automatizar consultas **[CONFERIR]**. Não
  substitui a busca nos portais dos órgãos, no Diário Oficial da União e nos
  portais estaduais/municipais.

## CNAE e natureza jurídica — IBGE/CONCLA

- **URLs oficiais:** [downloads CONCLA](https://concla.ibge.gov.br/classificacoes/download-concla.html)
  e [estrutura da natureza jurídica 2026](https://concla.ibge.gov.br/estrutura/natjur-estrutura/natureza-juridica-2026.html).
- **Formato/tamanho:** páginas HTML e arquivos de classificação para download;
  formato e tamanho do arquivo escolhido **[CONFERIR]**.
- **Atualização:** classificações são versionadas; registrar a versão usada.
- **Termos:** licença/termos específicos do arquivo **[CONFERIR]**.
- **Campos úteis:** código e descrição oficiais de CNAE e natureza jurídica. O
  projeto usa inicialmente as naturezas 304-2 (OS), 305-0 (OSCIP), 306-9
  (fundação privada), 307-7 (serviço social autônomo), 322-0 (organização
  religiosa), 323-9 (comunidade indígena) e 399-9 (associação privada). A tabela
  anterior usava 330-1 para Organização Social. Como a classificação publicada
  para 2026 mostra a categoria 304-2, a migração/convivência dos códigos nos
  arquivos da Receita deve ser confirmada **[CONFERIR]**. O código 331-0 não é
  tratado como OSC pelo projeto.
- **Limites:** natureza jurídica e CNAE não comprovam, isoladamente, elegibilidade
  para financiamento ou parceria.

## Região Metropolitana de Belo Horizonte

- **Fonte oficial:** [Agência RMBH](https://www.agenciarmbh.mg.gov.br/), que
  publica a composição metropolitana.
- **Uso:** configuração inicial de 34 municípios em
  `data/municipios_rmbh.csv`.
- **Limite:** conferir a composição vigente, nomes e correspondência com os
  códigos municipais da Receita em cada execução **[CONFERIR]**.

## Perfil institucional — Associação Nossa Cidade

- **Fonte institucional primária:** [Sobre nós](https://www.nossacidade.net/pt/about_us),
  [Fundo de Fortalecimento Institucional](https://www.nossacidade.net/pt/chapters/institucional),
  [perguntas frequentes](https://www.nossacidade.net/pt/faq) e projeto
  [Fábrica de Hortas](https://www.nossacidade.net/pt/projects/272-projeto-fabrica-de-hortas),
  consultados em **2026-12-03**.
- **Informações publicadas pela própria associação:** mobiliza recursos e
  financia projetos comunitários regenerativos na Grande BH. O site também
  descreve um Fundo de Fortalecimento Institucional, em parceria com o Programa
  Sabiás da PUC Minas, para iniciativas que desejam desenvolver estruturas,
  práticas e capacidades institucionais; a página informa apoio de até R$ 3.000.
  A página da Fábrica de Hortas registra atuação em hortas, produção de
  alimentos, cursos e reaproveitamento de resíduos orgânicos; é um exemplo de
  projeto publicado, não uma lista completa ou confirmação de atuação atual.
- **Uso no Radar:** orientar termos de busca e separar oportunidades de
  fortalecimento institucional, financiamento de projetos comunitários e
  execução direta de serviços. Essas informações não comprovam que a associação
  possa participar de um edital específico nem que esteja autorizada a
  redistribuir recursos públicos.
- **Limites:** é informação institucional autopublicada, não verificação de
  CNPJ, estatuto, certidões, experiência comprovada ou requisitos de
  elegibilidade. Confirmar esses dados com documentos oficiais da associação
  antes de preencher o perfil ou pontuar oportunidades. Os valores e programas
  podem mudar; consultar novamente antes de uso.

## Chamamentos públicos — Prefeitura de Belo Horizonte

- **Fonte oficial:** [Edital SMSP nº 01/2026 — Projeto Juventude em Movimento](https://prefeitura.pbh.gov.br/sites/default/files/estrutura-de-governo/seguranca/edital-para-publicacao-assinado.pdf),
  consultado em **2026-12-03**.
- **Registro da consulta:** o edital selecionou OSCs para executar um projeto
  municipal de juventude; o período publicado para apresentação de propostas
  foi de **2026-07-08 a 2026-08-06**, portanto estava encerrado na data desta
  consulta.
- **Uso e limite:** exemplo de parceria para execução direta, não evidência de
  elegibilidade da Associação Nossa Cidade. A aderência depende do objeto, dos
  requisitos do edital, do estatuto e da capacidade comprovada da proponente.
  Não foi confirmado, nesta consulta, chamamento aberto que se ajuste
  especificamente ao papel de apoiar ou financiar outras organizações.
