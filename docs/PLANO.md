# Plano do Radar Terceiro Setor

Decisões registradas em **2026-12-03**. O projeto começa pela RMBH e usa apenas
fontes públicas oficiais e gratuitas. O repositório não armazenará dados brutos
volumosos, informações de pessoas físicas nem contatos pessoais.

## Fase 1 — Estrutura e fontes

**Status: concluída.** Criados README, `.gitignore`, pastas `R/`, `data/`,
`docs/` e `identidade/`, além deste plano e do inventário de fontes.

- Decisão: separar dados brutos/cache do código e dos resultados pequenos; os
  diretórios brutos e cache são ignorados pelo Git. **Motivo:** evitar enviar
  arquivos grandes e permitir processamento local.
- Decisão: usar Receita Federal como fonte primária do CNPJ, PNCP para
  oportunidades e Mapa das OSC do IPEA como fonte auxiliar a avaliar. CNAE e
  natureza jurídica ajudam a filtrar, mas não determinam sozinhos se a entidade é
  OSC. **Motivo:** preservar a distinção entre cadastro jurídico e metodologia
  de classificação de OSC.
- Pendência: confirmar tamanho, versão, frequência precisa, termos de uso, layout
  e limites de cada extração junto às páginas oficiais antes da coleta; ver
  `docs/FONTES.md`.

## Fase 2 — Base da RMBH

**Status: script entregue; execução local pendente.**

- `R/gerar_base_rmbh.R` lê arquivos CSV/ZIP da Receita em lotes, conserva as
  fontes baixadas, mantém cache por arquivo para retomar e gera CSV com fonte e
  data da coleta. Não baixa os arquivos por conta própria: o volume varia e a
  extração deve ser controlada no notebook para não consumir disco/rede sem
  confirmação.
- Decisão: começar com os 34 municípios da RMBH e permitir selecionar municípios
  e UF por parâmetros. A lista está em `data/municipios_rmbh.csv`; não havia
  lista do Radar Comercial RMBH no clone, então foi usada a lista publicada pela
  Agência RMBH. **[CONFERIR]** composição vigente e correspondência dos nomes
  com a tabela de municípios da Receita.
- Decisão: considerar ativa a situação cadastral `02`; unir Estabelecimentos e
  Empresas para aplicar situação e natureza jurídica. Excluir telefones,
  e-mails, endereço e quadro societário do resultado por minimização de dados.
- Pendências **[CONFERIR]**: o layout vigente dos arquivos, a estrutura/codificação
  da tabela de municípios da Receita e os códigos de natureza jurídica
  configurados no script. O script para com erro se a tabela municipal não
  corresponder aos nomes, em vez de gerar uma base incompleta.
- Para executar, seguir README. A saída ainda não foi gerada: este ambiente não
  tem R instalado nem os arquivos oficiais locais. Não inventar ou versionar
  uma base sem coleta verificável.

## Fase 3 — Empresas com potencial de apoiar

**Status: planejada; não implementar nesta issue.**

- Criar critério transparente e pontuação de 0 a 100 usando porte, CNAE, situação
  cadastral, município e aparição em contratos públicos.
- Excluir empresário individual e MEI, pois os registros podem identificar
  pessoas físicas. Usar somente informação de pessoa jurídica e documentar os
  pesos e as limitações antes de calcular.

## Fase 4 — Licitações e chamamentos públicos

**Status: planejada; não implementar nesta issue.**

- Consultar a API oficial do PNCP por termos e CNAEs relacionados ao terceiro
  setor, filtrando pela região.
- Produzir tabela com órgão, objeto, valor, prazo e link. Revisão humana dos
  editais será necessária; confirmar limites e termos da API antes da automação.

## Fase 5 — Identidade e fichas

**Status: modelo entregue; gerador planejado.**

- `identidade/perfil-institucional.md` contém campos para o Diego preencher, sem
  inventar informações da associação.
- Depois, criar gerador local de rascunhos de respostas com revisão humana
  obrigatória. Não enviar formulários ou mensagens automaticamente.

## Fase 6 — Painel e rotina

**Status: planejada; não implementar nesta issue.**

- Decisão preliminar: começar com CSV/planilha local e cron local, sem Google
  Sheets, GitHub Pages ou Actions. Motivo: menor complexidade, sem publicar os
  dados e sem depender de serviços externos; a rotina exige que o notebook esteja
  disponível.
- Alternativas avaliadas: Google Sheets requer armazenamento/compartilhamento em
  serviço externo; Pages pode publicar informações e disponibilidade para
  repositório privado **[CONFERIR]**; Actions requer configuração de workflow e
  verificação dos limites/custos atuais. Nenhuma é necessária para a primeira
  rotina local.
- Se futuramente for necessário um painel web, reavaliar privacidade, plano e
  custos antes de escolher ou habilitar qualquer recurso; não publicar nem mudar
  configurações sem aprovação.

## Execução e riscos

- **Actions:** não foram executadas. Tempo de Actions e créditos usados: **0**.
  Créditos de ferramentas/agente não são expostos neste ambiente (**[CONFERIR]**).
- **Riscos:** arquivos CNPJ extensos; diferenças de layout entre versões; códigos
  municipais e de natureza jurídica ainda por validar; informação cadastral pode
  estar desatualizada; Mapa OSC pode conter organizações baixadas; editais exigem
  leitura humana. O repositório não contém dados pessoais ou dados reais coletados.

## Próximo passo para o Diego

Texto para colar em uma nova issue:

> Continue o Radar Terceiro Setor pela Fase 3. Primeiro confira o resultado da Fase 2 e valide as fontes/códigos marcados [CONFERIR]. Depois proponha e implemente uma pontuação explicável de 0 a 100 para empresas apoiadoras, excluindo empresário individual e MEI. Não colete dados pessoais nem publique ou envie nada.
