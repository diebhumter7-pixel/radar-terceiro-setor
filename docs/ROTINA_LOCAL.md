# Rotina local

Os dados brutos, parâmetros específicos da associação e resultados ficam no
notebook do Diego. O projeto não baixa arquivos da Receita automaticamente,
não envia dados e não configura cron por conta própria.

## Atualização manual

1. Confira a competência e o layout nos sites oficiais em `docs/FONTES.md`.
2. Atualize os ZIPs da Receita em `data/brutos/`; não os mova para o Git.
3. Rode o gerador da Fase 2 e depois o pontuador da Fase 3 conforme o README.
4. Consulte o PNCP com datas e códigos de modalidade atuais; revise prazos e
   editais manualmente.
5. Se o perfil institucional e as perguntas estiverem preenchidos, gere os
   rascunhos; revise-os antes de qualquer uso.
6. Rode `Rscript R/gerar_painel.R` para atualizar a página HTML local.

## Cron opcional

Só agende depois de validar a rotina manualmente e confirmar que os arquivos
locais foram atualizados. A amostra abaixo apenas recria o painel a partir dos
CSVs existentes; ela não baixa dados nem substitui as etapas de coleta. Troque
o caminho pelo caminho absoluto do repositório e confira o local de `Rscript`
com `command -v Rscript`.

```cron
0 7 * * 1 cd /CAMINHO/ABSOLUTO/radar-terceiro-setor && mkdir -p data/.cache && /CAMINHO/DO/Rscript R/gerar_painel.R >> data/.cache/painel.log 2>&1
```

Para habilitar, edite o crontab do próprio usuário com `crontab -e`, substitua
os caminhos, salve e confira a instalação com `crontab -l`. Para desativar,
remova apenas essa linha. Não use cron para consultar PNCP sem definir e revisar
o período, os códigos de modalidade e o volume esperado.

O painel é local e não deve ser copiado para GitHub Pages ou hospedagem sem
avaliação e autorização explícitas.
