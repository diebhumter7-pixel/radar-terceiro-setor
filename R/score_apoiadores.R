#!/usr/bin/env Rscript

source("R/funcoes_radar.R")

argumentos <- commandArgs(trailingOnly = TRUE)
if ("--ajuda" %in% argumentos || "-h" %in% argumentos) {
  cat(
    "Uso: Rscript R/score_apoiadores.R --base CSV",
    "[--cnaes data/cnaes_prioritarios.csv]",
    "[--municipios data/municipios_rmbh.csv]",
    "[--contratos CSV] [--saida data/apoiadores_priorizados.csv]\n"
  )
  quit(status = 0)
}

opcoes <- ler_opcoes(argumentos)
if (is.null(opcoes$base)) stop("Informe --base com a base de empresas gerada na Fase 2.")
if (!requireNamespace("readr", quietly = TRUE)) {
  stop("Instale o pacote necessário com install.packages('readr').")
}

arquivo_base <- opcoes$base
arquivo_cnaes <- opcoes$cnaes %||% "data/cnaes_prioritarios.csv"
arquivo_municipios <- opcoes$municipios %||% "data/municipios_rmbh.csv"
arquivo_contratos <- opcoes$contratos
saida <- opcoes$saida %||% "data/apoiadores_priorizados.csv"

ler_csv <- function(arquivo) {
  if (!file.exists(arquivo)) stop("Arquivo inexistente: ", arquivo)
  readr::read_csv(
    arquivo, col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE, progress = FALSE
  )
}

base <- ler_csv(arquivo_base)
if (!"natureza_juridica" %in% names(base)) {
  stop("A base precisa conter a coluna natureza_juridica para excluir empresários individuais.")
}
base$natureza_juridica <- normalizar_natureza(base$natureza_juridica)
base <- base[
  natureza_empresarial_elegivel(base$natureza_juridica), ,
  drop = FALSE
]
if (nrow(base) == 0) stop("Não há empresas elegíveis após excluir naturezas individuais.")

tabela_cnaes <- ler_csv(arquivo_cnaes)
if (!"cnae" %in% names(tabela_cnaes)) {
  stop("A configuração de CNAEs precisa ter a coluna cnae.")
}
cnaes_prioritarios <- tabela_cnaes$cnae
municipios <- ler_csv(arquivo_municipios)
if (!"municipio" %in% names(municipios)) {
  stop("A lista de municípios precisa ter a coluna municipio.")
}

cnpjs_contratos <- NULL
if (!is.null(arquivo_contratos)) {
  tabela_contratos <- ler_csv(arquivo_contratos)
  if (!all(c("cnpj", "fonte", "data_coleta") %in% names(tabela_contratos))) {
    stop("O arquivo de contratos precisa ter as colunas cnpj, fonte e data_coleta.")
  }
  if (nrow(tabela_contratos) == 0) {
    stop("O arquivo de contratos está vazio; omita --contratos até preenchê-lo.")
  }
  if (
    any(is.na(tabela_contratos$fonte) | !grepl("PNCP", tabela_contratos$fonte, ignore.case = TRUE)) ||
    any(is.na(as.Date(tabela_contratos$data_coleta)))
  ) {
    stop("Registre fonte PNCP e data_coleta válida em cada linha de contratos.")
  }
  cnpjs_contratos <- tabela_contratos$cnpj
  cnpjs_contratos <- normalizar_identificador(cnpjs_contratos)
  cnpjs_contratos <- unique(cnpjs_contratos[
    !is.na(cnpjs_contratos) & nchar(cnpjs_contratos) == 14
  ])
  if (length(cnpjs_contratos) == 0) {
    stop("O arquivo de contratos não contém CNPJs válidos com 14 caracteres.")
  }
}

base <- unique(base)
resultado <- pontuar_apoiadores(
  base, cnaes_prioritarios, municipios$municipio, cnpjs_contratos
)
resultado$fonte_pontuacao <- if (is.null(cnpjs_contratos)) {
  "Receita Federal - CNPJ; critérios documentados no Radar"
} else {
  "Receita Federal - CNPJ; PNCP - contratos informados"
}
resultado$data_pontuacao <- format(Sys.Date(), "%Y-%m-%d")
resultado <- resultado[
  order(-resultado$score_total, resultado$municipio, resultado$razao_social),
  , drop = FALSE
]
dir.create(dirname(saida), recursive = TRUE, showWarnings = FALSE)
readr::write_csv(resultado, saida, na = "")
message("Pontuação gravada em ", saida, " (", nrow(resultado), " estabelecimentos).")
