#!/usr/bin/env Rscript

source("R/funcoes_radar.R")

argumentos <- commandArgs(trailingOnly = TRUE)
if ("--ajuda" %in% argumentos || "-h" %in% argumentos) {
  cat(
    "Uso: Rscript R/consultar_contratos_pncp.R",
    "--base data/empresas_apoiadoras_rmbh.csv",
    "--data-inicial AAAA-MM-DD --data-final AAAA-MM-DD",
    "[--saida data/contratos_fornecedores.csv] [--reconsultar sim]\n"
  )
  quit(status = 0)
}

opcoes <- ler_opcoes(argumentos)
obrigatorias <- c("base", "data-inicial", "data-final")
faltantes <- setdiff(obrigatorias, names(opcoes))
if (length(faltantes) > 0) {
  stop("Informe: ", paste(paste0("--", faltantes), collapse = ", "))
}
if (!requireNamespace("jsonlite", quietly = TRUE)) {
  stop("Instale o pacote necessário com install.packages('jsonlite').")
}
if (!requireNamespace("readr", quietly = TRUE)) {
  stop("Instale o pacote necessário com install.packages('readr').")
}

data_inicial <- as.Date(opcoes[["data-inicial"]])
data_final <- as.Date(opcoes[["data-final"]])
if (is.na(data_inicial) || is.na(data_final) || data_final < data_inicial) {
  stop("Informe um período válido no formato AAAA-MM-DD.")
}
if (!file.exists(opcoes$base)) stop("Base de apoiadores não encontrada: ", opcoes$base)

base <- readr::read_csv(
  opcoes$base, col_types = readr::cols(.default = readr::col_character()),
  show_col_types = FALSE, progress = FALSE
)
if (!"cnpj" %in% names(base)) stop("A base de apoiadores precisa conter cnpj.")
cnpjs_alvo <- unique(normalizar_identificador(base$cnpj))
cnpjs_alvo <- cnpjs_alvo[
  !is.na(cnpjs_alvo) & grepl("^[0-9A-Z]{14}$", cnpjs_alvo)
]
if (length(cnpjs_alvo) == 0) {
  stop("A base não contém CNPJs empresariais válidos para cruzamento.")
}

api <- "https://pncp.gov.br/api/consulta/v1/contratos"
cache <- "data/.cache/pncp-contratos"
dir.create(cache, recursive = TRUE, showWarnings = FALSE)
saida <- opcoes$saida %||% "data/contratos_fornecedores.csv"
atualizar_cache <- identical(tolower(opcoes$reconsultar %||% "nao"), "sim")
tamanho_pagina <- 500L

ler_pagina <- function(data, pagina) {
  parametros <- c(
    dataInicial = format(data, "%Y%m%d"),
    dataFinal = format(data, "%Y%m%d"),
    pagina = pagina,
    tamanhoPagina = tamanho_pagina
  )
  query <- paste(
    paste0(names(parametros), "=", vapply(parametros, utils::URLencode, "", reserved = TRUE)),
    collapse = "&"
  )
  url <- paste0(api, "?", query)
  temporario <- tempfile(fileext = ".json")
  on.exit(unlink(temporario))
  status <- withCallingHandlers(
    utils::download.file(url, temporario, mode = "wb", quiet = TRUE),
    warning = function(aviso) {
      stop("Falha ao consultar contratos do PNCP: ", conditionMessage(aviso))
    }
  )
  if (!identical(status, 0L) && !identical(status, 0)) {
    stop("Falha ao consultar contratos do PNCP (código ", status, ").")
  }
  resposta <- jsonlite::fromJSON(
    paste(readLines(temporario, warn = FALSE, encoding = "UTF-8"), collapse = ""),
    simplifyVector = FALSE
  )
  if (!is.list(resposta) || is.null(resposta$data)) {
    stop("Resposta de contratos do PNCP sem o campo esperado 'data'.")
  }
  resposta$data
}

processar_dia <- function(data) {
  arquivo_hash <- tempfile()
  on.exit(unlink(arquivo_hash))
  writeLines(
    paste(
      "v1", format(data, "%Y%m%d"),
      paste(sort(cnpjs_alvo), collapse = ","),
      sep = "\n"
    ),
    arquivo_hash, useBytes = TRUE
  )
  chave <- unname(tools::md5sum(arquivo_hash))
  arquivo_cache <- file.path(
    cache, paste0(format(data, "%Y%m%d"), "-", chave, ".csv")
  )
  if (file.exists(arquivo_cache) && !atualizar_cache) {
    message("Usando cache: ", basename(arquivo_cache))
    return(arquivo_cache)
  }

  linhas <- list()
  pagina <- 1L
  repeat {
    registros <- ler_pagina(data, pagina)
    Sys.sleep(0.25)
    if (length(registros) == 0) break

    identificadores <- character(length(registros))
    tipos_pessoa <- character(length(registros))
    controles <- character(length(registros))
    for (i in seq_along(registros)) {
      registro <- registros[[i]]
      if (is.null(registro$niFornecedor)) {
        stop("Resposta do PNCP sem niFornecedor; confira o schema antes de prosseguir.")
      }
      if (is.null(registro$tipoPessoaFornecedor)) {
        stop(
          "Resposta do PNCP sem tipoPessoaFornecedor; nenhum identificador será ",
          "considerado até ser possível excluir pessoas físicas."
        )
      }
      identificadores[i] <- as.character(registro$niFornecedor)
      tipos_pessoa[i] <- as.character(registro$tipoPessoaFornecedor)
      controles[i] <- as.character(registro$numeroControlePNCP %||% "")
    }
    fornecedores <- selecionar_cnpjs_fornecedores_pj(
      identificadores, tipos_pessoa, cnpjs_alvo
    )
    if (length(fornecedores) > 0) {
      for (cnpj in fornecedores) {
        ids <- unique(controles[
          normalizar_identificador(identificadores) == cnpj &
            toupper(trimws(tipos_pessoa)) == "PJ"
        ])
        linhas[[length(linhas) + 1L]] <- data.frame(
          cnpj = cnpj,
          fonte = paste0(
            "PNCP - API de contratos; controle ",
            if (length(ids) > 0 && nzchar(ids[1])) ids[1] else "[CONFERIR]"
          ),
          data_coleta = format(Sys.Date(), "%Y-%m-%d"),
          stringsAsFactors = FALSE
        )
      }
    }
    if (length(registros) < tamanho_pagina) break
    pagina <- pagina + 1L
  }

  parte <- paste0(arquivo_cache, ".part")
  if (length(linhas) == 0) {
    utils::write.csv(
      data.frame(cnpj = character(), fonte = character(), data_coleta = character()),
      parte, row.names = FALSE, fileEncoding = "UTF-8"
    )
  } else {
    utils::write.csv(
      unique(do.call(rbind, linhas)), parte, row.names = FALSE,
      fileEncoding = "UTF-8", na = ""
    )
  }
  if (!file.rename(parte, arquivo_cache)) {
    stop("Falha ao concluir cache de contratos PNCP: ", arquivo_cache)
  }
  arquivo_cache
}

particoes <- vapply(
  seq(data_inicial, data_final, by = "day"),
  processar_dia,
  character(1)
)
resultados <- lapply(particoes, function(arquivo) {
  readr::read_csv(
    arquivo, col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE, progress = FALSE
  )
})
resultado <- unique(do.call(rbind, resultados))
dir.create(dirname(saida), recursive = TRUE, showWarnings = FALSE)
readr::write_csv(resultado, saida, na = "")
message(
  "Fornecedores PJ associados a empresas apoiadoras gravados em ",
  saida, " (", nrow(resultado), " registros)."
)
