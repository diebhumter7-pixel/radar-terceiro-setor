#!/usr/bin/env Rscript

source("R/funcoes_radar.R")

argumentos <- commandArgs(trailingOnly = TRUE)
if ("--ajuda" %in% argumentos || "-h" %in% argumentos) {
  cat(
    "Uso: Rscript R/gerar_painel.R",
    "[--entidades data/entidades_rmbh.csv]",
    "[--apoiadores data/apoiadores_priorizados.csv]",
    "[--oportunidades data/oportunidades_pncp.csv]",
    "[--saida data/painel/index.html]\n"
  )
  quit(status = 0)
}

opcoes <- ler_opcoes(argumentos)
arquivos <- c(
  entidades = opcoes$entidades %||% "data/entidades_rmbh.csv",
  apoiadores = opcoes$apoiadores %||% "data/apoiadores_priorizados.csv",
  oportunidades = opcoes$oportunidades %||% "data/oportunidades_pncp.csv"
)
explicitos <- c(
  "entidades" %in% names(opcoes),
  "apoiadores" %in% names(opcoes),
  "oportunidades" %in% names(opcoes)
)
for (i in seq_along(arquivos)) {
  if (explicitos[i] && !file.exists(arquivos[i])) {
    stop("Arquivo informado não encontrado: ", arquivos[i])
  }
}
disponiveis <- file.exists(arquivos)
if (!any(disponiveis)) {
  stop("Nenhum CSV de entidades, apoiadores ou oportunidades foi encontrado.")
}

escapar_html <- function(x) {
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  x <- gsub("\"", "&quot;", x, fixed = TRUE)
  gsub("'", "&#39;", x, fixed = TRUE)
}

ler_dados <- function(arquivo) {
  tryCatch(
    read.csv(
      arquivo, stringsAsFactors = FALSE, check.names = FALSE,
      colClasses = "character", fileEncoding = "UTF-8"
    ),
    error = function(e) stop("Não foi possível ler ", arquivo, ": ", conditionMessage(e))
  )
}

rotulos <- c(
  entidades = "Organizações do terceiro setor",
  apoiadores = "Empresas apoiadoras potenciais",
  oportunidades = "Oportunidades públicas"
)
dados <- lapply(arquivos[disponiveis], ler_dados)
titulos <- names(dados)
html <- c(
  "<!doctype html>",
  '<html lang="pt-BR"><head><meta charset="utf-8">',
  '<meta name="viewport" content="width=device-width, initial-scale=1">',
  "<title>Radar Terceiro Setor</title>",
  paste0(
    "<style>body{font:16px system-ui,sans-serif;max-width:1100px;margin:2rem auto;",
    "padding:0 1rem;color:#17202a}h1,h2{color:#145a32}.resumo{display:flex;",
    "gap:1rem;flex-wrap:wrap}.cartao{border:1px solid #ccd1d1;border-radius:8px;",
    "padding:1rem;min-width:190px}table{border-collapse:collapse;width:100%;",
    "margin:1rem 0 2rem}th,td{border:1px solid #ccd1d1;padding:.5rem;",
    "text-align:left;vertical-align:top}th{background:#eaf2f8}small{color:#566573}",
    "</style></head><body>"
  ),
  "<h1>Radar Terceiro Setor</h1>",
  paste0("<p>Gerado localmente em ", format(Sys.Date(), "%Y-%m-%d"), "."),
  "<br>Este arquivo não é publicado nem envia dados.</p>",
  '<div class="resumo">'
)

for (nome in titulos) {
  html <- c(
    html,
    paste0(
      '<div class="cartao"><strong>', escapar_html(rotulos[[nome]]),
      "</strong><br>", nrow(dados[[nome]]), " registros</div>"
    )
  )
}
html <- c(html, "</div>")

colunas_por_tabela <- list(
  entidades = c("cnpj", "razao_social", "municipio", "uf", "cnae_principal"),
  apoiadores = c("cnpj", "razao_social", "municipio", "uf", "score_total"),
  oportunidades = c(
    "orgao", "objeto", "valor_estimado", "prazo", "termos_encontrados", "link"
  )
)
for (nome in titulos) {
  tabela <- dados[[nome]]
  colunas <- intersect(colunas_por_tabela[[nome]], names(tabela))
  if (length(colunas) == 0) {
    stop("Nenhuma coluna de exibição reconhecida no arquivo de ", nome, ".")
  }
  exibidos <- head(tabela[, colunas, drop = FALSE], 50)
  html <- c(
    html,
    paste0("<h2>", escapar_html(rotulos[[nome]]), "</h2>"),
    paste0(
      "<small>Exibindo até 50 linhas; o CSV local contém a base completa.</small>"
    ),
    "<table><thead><tr>",
    paste0("<th>", escapar_html(colunas), "</th>", collapse = ""),
    "</tr></thead><tbody>"
  )
  for (i in seq_len(nrow(exibidos))) {
    valores <- vapply(exibidos[i, , drop = FALSE], function(x) {
      if (is.na(x) || !nzchar(x)) "" else escapar_html(x)
    }, character(1))
    html <- c(
      html, "<tr>",
      paste0("<td>", valores, "</td>", collapse = ""),
      "</tr>"
    )
  }
  html <- c(html, "</tbody></table>")
}
html <- c(html, "</body></html>")

saida <- opcoes$saida %||% "data/painel/index.html"
dir.create(dirname(saida), recursive = TRUE, showWarnings = FALSE)
writeLines(html, saida, useBytes = TRUE)
message("Painel local gravado em ", saida, ".")
