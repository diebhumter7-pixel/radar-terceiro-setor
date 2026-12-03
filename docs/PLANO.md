# Plano do Radar Terceiro Setor

Atualizado em **2026-12-03**. O projeto usa fontes públicas oficiais, mantém
arquivos grandes e resultados locais fora do Git e não envia dados a terceiros.
Nenhum dado real da associação foi inventado.

## Fase 1 — Estrutura e fontes

**Status: concluída.** Estrutura, README e inventário de fontes em
`docs/FONTES.md` criados. Fontes, layout, licença e periodicidade ainda precisam
ser conferidos na competência usada em cada coleta.

## Fase 2 — Base da RMBH

**Status: script entregue; execução local pendente.**

- `R/gerar_base_rmbh.R` lê arquivos CSV/ZIP da Receita em lotes e mantém cache
  local para retomar o processamento. Produz organizações ativas com os campos
  cadastrais necessários, sem contatos, endereços ou quadro societário.
- O filtro de natureza jurídica foi atualizado com categorias de OSC da CONCLA
  e mantém `3301` para registros classificados como Organização Social na tabela
  anterior. `3310` foi retirado: não deve ser tratado como OSC sem evidência; a
  tabela consultada o identifica como condomínio. **[CONFERIR]** a migração de
  códigos e a versão efetivamente usada pela Receita antes de interpretar os
  registros.
- A opção `--saida-apoiadores` gera, junto ao fluxo da Fase 2, uma base local de
  estabelecimentos ativos de pessoas jurídicas empresariais. Exclui as naturezas
  `2135` (Empresário Individual) e `2305` (EIRELI), além de CNPJs com `opcao_mei`
  marcada como `S` na tabela Simples. **[CONFERIR]** cabeçalho, semântica e
  atualidade do indicador MEI na competência baixada. O processamento para se
  não encontrar um estado MEI para cada CNPJ básico da área.
- Pendências locais: obter os CSVs/ZIPs oficiais, conferir o layout vigente, os
  códigos de município, as naturezas jurídicas e o indicador MEI; executar os
  scripts e revisar os resumos sem compartilhar arquivos brutos.
- O cadastro de OSCs é uma base de identificação, não uma lista de contatos.
  Com `--saida-contatos`, o script gera opcionalmente
  `data/contatos_cnpj_rmbh.csv` com telefone/e-mail cadastrados na Receita,
  separados da base principal e rotulados como não verificados enquanto canais
  institucionais. O arquivo é local e ignorado pelo Git. Contatos do Mapa das
  OSCs não são raspados em massa; canais confirmados individualmente podem ser
  registrados em `data/contatos_institucionais.csv`.
- CNPJ deve ser lido e gravado como texto. A Receita informou a adoção de CNPJ
  alfanumérico para novas inscrições a partir de julho de 2026; o código evita
  conversão numérica, mas o suporte ao layout alfanumérico da competência requer
  validação **[CONFERIR]**.

## Fase 3 — Empresas com potencial de apoiar

**Status: pontuação e consulta de contratos implementadas; configuração e validação local pendentes.**

`R/score_apoiadores.R` calcula uma pontuação explicável de até 100 pontos:

| Critério | Pontos | Regra |
|---|---:|---|
| Situação cadastral | 20 | CNPJ ativo (`02`); não ativo recebe zero. |
| Porte | até 25 | Demais portes: 25; EPP: 15; micro: 8; desconhecido: zero. |
| CNAE | 30 | CNAE principal ou secundário consta em `data/cnaes_prioritarios.csv`. |
| Localidade | 15 | Município consta na lista de municípios-alvo informada. |
| Contratos públicos | 10 | CNPJ consta no CSV local de fornecedores com contrato PNCP. |

Empresário Individual, EIRELI e registros marcados como MEI são retirados antes
da pontuação. CNAEs prioritários começam sem valores, pois a missão e as
atividades formais e os CNAEs da associação ainda precisam ser confirmados. O
site institucional descreve financiamento de projetos comunitários regenerativos
na Grande BH e fortalecimento de organizações; isso orienta a pesquisa, mas não
basta para inferir CNAEs, intenção de doação ou elegibilidade. A pontuação mede
apenas aderência aos critérios configurados e não garante apoio. Sem CNAEs ou
uma lista verificável de contratos, a saída sinaliza que esses dados não foram
verificados.

`R/consultar_contratos_pncp.R` consulta contratos por período e cruza
`niFornecedor` com a base local de empresas. Para cada candidato, consulta o
detalhe oficial do contrato e só persiste a correspondência se `tipoPessoa = PJ`
e o identificador coincidir; CPFs e fornecedores estrangeiros não são exportados.
O script para se os campos necessários estiverem ausentes. Não foi feita
consulta real aqui; a resposta da API ainda precisa de validação no notebook
**[CONFERIR]**. Sem executar esse script, contratos ficam não verificados.

## Fase 4 — Licitações e chamamentos públicos

**Status: consulta implementada; validação real da API e classificação de
aderência pendentes.**

`R/consultar_oportunidades_pncp.R` usa a API oficial
`/api/consulta/v1/contratacoes/publicacao`, pagina resultados por data e
modalidade, restringe opcionalmente UF/município e filtra objetos com a lista de
`data/palavras_chave.csv`. Mantém partições filtradas em `data/.cache/pncp` para
retomar; `--reconsultar sim` atualiza a consulta. O tamanho de página de até 500
foi confirmado no OpenAPI consultado em 2026-12-03; não foi confirmada quota,
SLA ou frequência garantida. `R/consultar_contratos_pncp.R` usa também o
endpoint oficial `/api/consulta/v1/contratos`, com períodos curtos e paginação
para cruzar os CNPJs empresariais da base local. As partições filtradas são
mantidas em `data/.cache/pncp-contratos`; `--reconsultar sim` atualiza o cache.

A saída traz órgão, objeto, valor estimado, prazo, link, termos encontrados,
fonte e data da coleta. Registros sem prazo permanecem para conferência manual;
registros com prazo vencido são excluídos. O endpoint não expõe filtro por CNAE:
o filtro de oportunidade é por texto, enquanto CNAE é usado na pontuação de
empresas. Códigos de modalidade e nomes dos campos retornados ainda devem ser
conferidos no OpenAPI antes da primeira execução **[CONFERIR]**. Nenhum edital é
considerado elegível sem revisão humana.

O site da Associação Nossa Cidade descreve apoio a projetos comunitários
regenerativos na Grande BH e um fundo de fortalecimento institucional. Assim, a
triagem deve separar: (1) editais que financiam ou fortalecem OSCs; (2) parcerias
em que a associação executaria diretamente um projeto; e (3) licitações de
compras/serviços, que só fazem sentido se o objeto e a capacidade institucional
forem compatíveis. Apoiar outras ONGs, por si só, não torna a associação apta a
executar qualquer edital nem a repassar recursos públicos a terceiros.

Na pesquisa oficial registrada em `docs/FONTES.md`, o edital SMSP nº 01/2026 da
PBH para o Projeto Juventude em Movimento teve inscrições de 2026-07-08 a
2026-08-06 e já estava encerrado na consulta de 2026-12-03. É apenas exemplo de
parceria para execução direta, não uma oportunidade aberta nem uma confirmação
de elegibilidade. Não foi confirmado chamamento aberto que se ajuste
especificamente ao papel de apoiar ou financiar outras organizações. A lista
deve ser atualizada antes de cada decisão ou candidatura.

`data/palavras_chave_template.csv` agora contém termos iniciais derivados das
informações institucionais publicadas, incluindo fortalecimento organizacional,
projetos comunitários, agricultura urbana e segurança alimentar. Revise-os com a
associação antes de copiar o arquivo para uso: são termos de busca, não critérios
de elegibilidade nem confirmação de que o PNCP contém chamadas compatíveis.

## Fase 5 — Identidade e fichas

**Status: modelo e gerador entregues; preenchimento e revisão humanos pendentes.**

`identidade/perfil-institucional_template.md` permanece com `[PREENCHER]`;
copie-o para o arquivo local `identidade/perfil-institucional.md`. O template
`identidade/perguntas-formulario_template.csv` liga perguntas aos campos do
perfil após ser copiado para o arquivo local `identidade/perguntas-formulario.csv`.
`R/gerar_rascunho_formulario.R` cria rascunhos locais, mantém campos não
preenchidos como `[PREENCHER]` e não envia respostas, formulários ou mensagens.

## Fase 6 — Painel e rotina

**Status: painel local e instruções de rotina entregues; execução/agendamento pendentes.**

`R/gerar_painel.R` cria um HTML local, sem serviço externo, biblioteca remota ou
publicação. A rotina opcional usa cron local, descrita em
`docs/ROTINA_LOCAL.md`; não foi instalado nem ativado nenhum agendamento.
Escolha tomada: arquivos CSV + painel local + cron local, pela menor
complexidade, custo e exposição de dados. Google Sheets, GitHub Pages e Actions
não são necessários para o uso inicial e não foram habilitados.

## Execução e riscos

- **Actions:** não foram executadas; tempo de execução e créditos de Actions: **0**.
- **Créditos de agente/ferramenta:** não são expostos neste ambiente
  **[CONFERIR]**.
- **Execução local:** não realizada; este ambiente não tem R nem os arquivos
  oficiais. Nenhum CSV com dados reais foi criado.
- **Riscos:** volumes grandes e mudanças de layout; códigos de natureza jurídica
  com transição de classificação; mapeamento municipal; indicador MEI; suporte a
  CNPJ alfanumérico; modalidades e resposta da API PNCP; termos/quota de consulta
  não confirmados; editais e aderência exigem análise humana. Não há fonte única
  que forneça todos os contatos institucionais ou todos os editais compatíveis.

## Planilha final e limites de cobertura

O Radar deve manter três tabelas locais separadas: (1) OSCs identificadas por
CNPJ e situação cadastral; (2) empresas ativas priorizadas como **potenciais**
apoiadoras, sem inferir intenção de patrocinar; e (3) oportunidades públicas
classificadas como fomento/parceria ou contratação, com órgão, fonte, data e
prazo. O usuário pode abrir os CSVs no LibreOffice/Excel e cruzá-los por CNPJ
quando aplicável.

Telefone e e-mail não serão copiados em massa do Mapa das OSCs: a própria
plataforma informa que não fornece esses campos em um arquivo consolidado para
evitar spam e propaganda. O usuário pode optar por gerar, localmente, uma tabela
separada dos contatos cadastrais da Receita; ela identifica esses dados como não
verificados enquanto canais institucionais e não envia mensagens. Confirme cada
contato antes de utilizá-lo. Canais institucionais verificados individualmente
podem ser registrados no arquivo local baseado em
`data/contatos_institucionais_template.csv`.

Não é possível garantir “todos” os editais relevantes: chamamentos e programas
são publicados em múltiplos portais e diários oficiais, e o PNCP cobre compras
e contratações, não todo o fomento. A estratégia é declarar as fontes e o
período consultado, deduplicar resultados e indicar a data da última verificação.
O Transferegov é fonte para programas e transferências federais; completá-lo com
portais oficiais de Minas Gerais, dos municípios da RMBH e dos órgãos
financiadores. Cada resultado exige leitura do edital e validação humana da
elegibilidade.

## Próximo passo para o Diego

Texto curto para a próxima issue:

> Rode localmente os scripts das Fases 2 a 6 conforme o README, usando arquivos oficiais atuais. Corrija qualquer erro de layout ou API sem enviar dados brutos; envie apenas mensagens de erro e contagens agregadas para revisão.
