# Radar Terceiro Setor RMBH

Catálogo aberto das ONGs e OSCs dos 34 municípios da Região Metropolitana de Belo Horizonte e das empresas com histórico de doação por leis de incentivo, feito para apoiar a captação de recursos da Associação Nossa Cidade (ANC).

Autor: Diego Souza Vasconcelos. Versão 1, dezembro de 2026.

## Resultado em números

- 7.600 entidades no radar, em 4 áreas: Educação e Cultura (1.420), Assistência e Saúde (672), Meio Ambiente e Clima (202) e Desenvolvimento Social (5.306).
- 8.658 entidades separadas para avaliação, sem apagar nada: 6.261 religiosas, 1.789 fora do radar e 608 de esporte e lazer.
- 6.967 das 7.600 entidades do radar (92%) têm e-mail ou telefone no cadastro da Receita Federal.
- 787 empresas ativas que já doam pela Lei Rouanet (cultura) e 309 pela Lei de Incentivo ao Esporte. 232 aparecem nas duas listas.
- 32 itens na Rede ANC (a própria ANC, projetos apoiados, parceiros e redes). Só 4 têm CNPJ confirmado.

## Como foi feito

1. Dados abertos: cadastro de CNPJ da Receita Federal (atualização de novembro de 2026), processado em R.
2. Recorte: entidades do terceiro setor nos 34 municípios da RMBH, depuradas por regras automáticas (16.258 entidades).
3. Classificação por área de atuação e separação do que fica fora do foco (religiosas, esporte e lazer, fora do radar).
4. Contatos: e-mail e telefone do próprio cadastro da Receita.
5. Empresas doadoras pela Lei Rouanet: dados do Salic, comparando o total doado hoje com o de janeiro de 2022 para estimar a recorrência.
6. Empresas doadoras pela Lei de Incentivo ao Esporte: Painel de Transparência do Ministério do Esporte (dados até 01/04/2026), somando por raiz de CNPJ e mantendo só as empresas da RMBH.
7. Resultado final em uma planilha do Google com resumo, abas por área, Rede ANC e doadores.

Ferramentas: R (Posit Cloud e computador local), Google Sheets e GitHub.

## Limites desta versão

- A classificação por área é automática e pode errar.
- E-mail e telefone vêm da Receita e podem estar desatualizados.
- A recorrência das empresas é estimada. A Lei Rouanet cobre só cultura.
- Saúde e pessoa com deficiência (Pronon e Pronas/PCD), criança e idoso: não há lista pública de doadores.
- A Receita não informa o responsável pela entidade.
- Coletivos e pessoas físicas, sem CNPJ, não entram.

## Privacidade

Este repositório não contém contatos de entidades nem dados de pessoas físicas. A planilha com os contatos não é pública. Os CPFs de pessoas físicas que aparecem no painel do esporte foram descartados.

## Próximos passos

- Buscar o e-mail das empresas doadoras na Receita, só para as que aparecem nas listas.
- Estimar potenciais doadores de saúde, criança e idoso por regime de Lucro Real, porte e ramo.
- Cruzar a base geral de empresas da Receita com o radar.
- Achar o CNPJ dos itens da Rede ANC que ficaram sem confirmação.
- Decidir o destino de 475 escolas, 91 entidades do Sistema S e 14 sindicatos.
- Publicar os scripts em R, sem dados pessoais.

## Fontes

- Receita Federal, dados abertos do CNPJ: https://dadosabertos.rfb.gov.br/CNPJ/dados_abertos_cnpj/
- Salic, Lei Rouanet (Ministério da Cultura).
- Painel de Transparência da Lei de Incentivo ao Esporte (Ministério do Esporte).
- Pronon e Pronas/PCD (Ministério da Saúde): https://www.gov.br/saude/pt-br/se/pronon-e-pronas-pcd
