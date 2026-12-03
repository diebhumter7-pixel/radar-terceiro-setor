#!/usr/bin/env Rscript

source("R/funcoes_radar.R")

argumentos <- commandArgs(trailingOnly = TRUE)
if ("--ajuda" %in% argumentos || "-h" %in% argumentos) {
  cat(
    "Uso: Rscript R/gerar_rascunho_formulario.R",
    "[--perfil identidad/perfil-institucional.md]",
    "[--perguntas identidad/perguntas-formulario.csv]",
    "[--saida identidad/rascunho_formulario.md]\n"
  )
  quit(status = 0)
}

opcoes <- ler_opcoes(argumentos)
perfil <- opcoes$perfil %||% "identidad/perfil-institucional.md"
arquivo_perguntas <- opcoes$perguntas %||% "identidad/perguntas-formulario.csv"
saida <- opcoes$saida %||% "identidad/rascunho_formulario.md"
if (!requireNamespace("readr", quietly = TRUE)) {
  stop("Instale o pacote necessário com install.packages('readr').")
}
if (!file.exists(perfil)) stop("Perfil institucional não encontrado: ", perfil)
if (!file.exists(arquivo_perguntas)) {
  stop("Arquivo de perguntas não encontrado: ", arquivo_perguntas)
}

linhas <- readLines(perfil, warn = FALSE, encoding = "UTF-8")
campos <- list()
for (linha in linhas) {
  correspondencia <- regexec(
    "^- \\*\\*(.+?):\\*\\*\\s*(.*)$", linha, perl = TRUE
  )
  if (correspondencia[[1]][1] != -1) {
    partes <- regmatches(linha, correspondencia)[[1]]
    campos[[partes[2]]] <- partes[3]
  }
}
if (length(campos) == 0) {
  stop("Nenhum campo reconhecido no perfil institucional.")
}

perguntas <- readr::read_csv(
  arquivo_perguntas,
  col_types = readr::cols(.default = readr::col_character()),
  show_col_types = FALSE, progress = FALSE
)
if (!all(c("campo", "pergunta") %in% names(perguntas))) {
  stop("O arquivo de perguntas precisa conter as colunas campo e pergunta.")
}
perguntas <- perguntas[
  !is.na(perguntas$campo) & nzchar(perguntas$campo) &
    !is.na(perguntas$pergunta) & nzchar(perguntas$pergunta),
  , drop = FALSE
]
if (nrow(perguntas) == 0) {
  stop("Adicione perguntas e o campo correspondente em ", arquivo_perguntas, ".")
}

campos_nao_encontrados <- setdiff(unique(perguntas$campo), names(campos))
if (length(campos_nao_encontrados) > 0) {
  stop(
    "Campos não encontrados no perfil: ",
    paste(campos_nao_encontrados, collapse = ", ")
  )
}

linhas_saida <- c(
  "# Rascunho de respostas para revisão",
  "",
  "> Rascunho local gerado a partir do perfil institucional. Revise cada resposta;",
  "> não envie este arquivo automaticamente.",
  ""
)
for (i in seq_len(nrow(perguntas))) {
  resposta <- campos[[perguntas$campo[i]]]
  if (is.na(resposta) || !nzchar(resposta) || resposta == "[PREENCHER]") {
    resposta <- "[PREENCHER]"
  }
  linhas_saida <- c(
    linhas_saida,
    paste0("## ", perguntas$pergunta[i]),
    "",
    resposta,
    "",
    paste0("_Campo de origem: ", perguntas$campo[i], "._"),
    ""
  )
}
dir.create(dirname(saida), recursive = TRUE, showWarnings = FALSE)
writeLines(linhas_saida, saida, useBytes = TRUE)
message("Rascunho local gravado em ", saida, ". Revise antes de qualquer uso.")
