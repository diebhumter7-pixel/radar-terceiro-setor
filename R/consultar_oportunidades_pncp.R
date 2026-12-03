#!/usr/bin/env Rscript

source("R/funcoes_radar.R")

argumentos <- commandArgs(trailingOnly = TRUE)
if ("--ajuda" %in% argumentos || "-h" %in% argumentos) {
  cat(
    "Uso: Rscript R/consultar_oportunidades_pncp.R",
    "--data-inicial AAAA-MM-DD --data-final AAAA-MM-DD",
    "--modalidades CODIGO1,CODIGO2 [--uf MG]",
    "[--municipio-ibge CODIGO | --municipios-ibge COD1,COD2]",
    "[--palavras data/palavras_chave.csv]",
    "[--saida data/oportunidades_pncp.csv]\n"
  )
  quit(status = 0)
}

opcoes <- ler_opcoes(argumentos)
obrigatorias <- c("data-inicial", "data-final", "modalidades")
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
modalidades <- unique(trimws(strsplit(opcoes$modalidades, ",", fixed = TRUE)[[1]]))
if (length(modalidades) == 0 || any(!grepl("^[0-9]+$", modalidades))) {
  stop("Informe códigos de modalidade numéricos separados por vírgula.")
}
uf <- toupper(opcoes$uf %||% "")
if (nzchar(uf) && !grepl("^[A-Z]{2}$", uf)) stop("Informe uma UF com duas letras.")
if (!is.null(opcoes[["municipio-ibge"]]) &&
    !is.null(opcoes[["municipios-ibge"]])) {
  stop("Use --municipio-ibge ou --municipios-ibge, não ambos.")
}
municipios_ibge <- opcoes[["municipios-ibge"]] %||%
  opcoes[["municipio-ibge"]] %||% ""
if (nzchar(municipios_ibge)) {
  municipios_ibge <- unique(trimws(
    strsplit(municipios_ibge, ",", fixed = TRUE)[[1]]
  ))
  if (any(!grepl("^[0-9]{7}$", municipios_ibge))) {
    stop("Cada código IBGE municipal deve conter sete dígitos.")
  }
} else {
  municipios_ibge <- ""
}

arquivo_palavras <- opcoes$palavras %||% "data/palavras_chave.csv"
if (!file.exists(arquivo_palavras)) stop("Arquivo inexistente: ", arquivo_palavras)
palavras <- readr::read_csv(
  arquivo_palavras, col_types = readr::cols(.default = readr::col_character()),
  show_col_types = FALSE, progress = FALSE
)
if (!"termo" %in% names(palavras)) {
  stop("A lista de palavras-chave precisa ter uma coluna chamada termo.")
}
termos <- trimws(palavras$termo)
termos <- termos[!is.na(termos) & nzchar(termos)]
if (length(termos) == 0) {
  stop("Cadastre pelo menos uma palavra-chave em ", arquivo_palavras, ".")
}
termos_normalizados <- normalizar_texto(termos)
validos <- !is.na(termos_normalizados) & nzchar(termos_normalizados)
termos <- termos[validos]
termos_normalizados <- termos_normalizados[validos]
if (length(termos) == 0) stop("As palavras-chave não contêm letras ou números.")

api <- "https://pncp.gov.br/api/consulta/v1/contratacoes/publicacao"
cache <- "data/.cache/pncp"
dir.create(cache, recursive = TRUE, showWarnings = FALSE)
saida <- opcoes$saida %||% "data/oportunidades_pncp.csv"
atualizar_cache <- identical(tolower(opcoes$reconsultar %||% "nao"), "sim")
tamanho_pagina <- 500L

obter_campo <- function(objeto, caminhos) {
  for (caminho in caminhos) {
    valor <- objeto
    for (parte in strsplit(caminho, ".", fixed = TRUE)[[1]]) {
      if (!is.list(valor) || is.null(valor[[parte]])) {
        valor <- NULL
        break
      }
      valor <- valor[[parte]]
    }
    if (!is.null(valor) && length(valor) > 0 && !is.list(valor)) {
      return(as.character(valor[[1]]))
    }
  }
  NA_character_
}

data_api <- function(x) {
  x <- substr(x %||% "", 1, 10)
  if (!nzchar(x)) return(NA_character_)
  data <- if (grepl("^[0-9]{8}$", x)) {
    as.Date(x, format = "%Y%m%d")
  } else {
    as.Date(x)
  }
  if (is.na(data)) NA_character_ else format(data, "%Y-%m-%d")
}

ler_pagina <- function(data, modalidade, pagina, municipio_ibge) {
  parametros <- c(
    dataInicial = format(data, "%Y%m%d"),
    dataFinal = format(data, "%Y%m%d"),
    codigoModalidadeContratacao = modalidade,
    pagina = pagina,
    tamanhoPagina = tamanho_pagina
  )
  if (nzchar(uf)) parametros <- c(parametros, uf = uf)
  if (nzchar(municipio_ibge)) {
    parametros <- c(parametros, codigoMunicipioIbge = municipio_ibge)
  }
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
      stop("Falha ao consultar o PNCP: ", conditionMessage(aviso))
    }
  )
  if (!identical(status, 0L) && !identical(status, 0)) {
    stop("Falha ao consultar o PNCP (código ", status, ").")
  }
  resposta <- jsonlite::fromJSON(
    paste(readLines(temporario, warn = FALSE, encoding = "UTF-8"), collapse = ""),
    simplifyVector = FALSE
  )
  if (!is.list(resposta) || is.null(resposta$data)) {
    stop("Resposta do PNCP sem o campo esperado 'data'.")
  }
  resposta$data
}

extrair_registro <- function(registro, data, modalidade, municipio_ibge) {
  objeto <- obter_campo(registro, c("objetoCompra", "objeto", "descricao"))
  orgao <- obter_campo(
    registro,
    c("orgaoEntidade.razaoSocial", "orgaoEntidade.nome", "orgaoEntidade.nomeRazaoSocial")
  )
  if (is.na(objeto) || is.na(orgao)) {
    stop("Resposta do PNCP sem órgão ou objeto nos campos documentados.")
  }
  data_encerramento <- obter_campo(
    registro,
    c("dataEncerramentoProposta", "dataFimProposta")
  )
  prazo <- data_api(data_encerramento)
  if (!is.na(prazo) && as.Date(prazo) < Sys.Date()) return(NULL)

  texto <- normalizar_texto(objeto)
  corresponde <- vapply(
    termos_normalizados,
    function(termo) nzchar(termo) && grepl(termo, texto, fixed = TRUE),
    logical(1)
  )
  correspondencias <- termos[corresponde]
  if (length(correspondencias) == 0) return(NULL)

  data_publicacao <- obter_campo(
    registro, c("dataPublicacaoPncp", "dataPublicacao")
  )
  valor <- obter_campo(
    registro, c("valorTotalEstimado", "valorTotal", "valorEstimado")
  )
  link <- obter_campo(
    registro, c("linkSistemaOrigem", "linkProcessoEletronico")
  )
  data.frame(
    numero_controle_pncp = obter_campo(registro, c("numeroControlePNCP")),
    modalidade = modalidade,
    municipio_ibge = municipio_ibge,
    orgao = orgao,
    objeto = objeto,
    valor_estimado = valor,
    prazo = prazo,
    link = link,
    termos_encontrados = paste(correspondencias, collapse = "; "),
    data_publicacao = data_api(data_publicacao),
    fonte = "PNCP - API de Consulta",
    data_coleta = format(Sys.Date(), "%Y-%m-%d"),
    stringsAsFactors = FALSE
  )
}

baixar_particao <- function(data, modalidade, municipio_ibge) {
  configuracao <- paste(
    "v2", format(data, "%Y%m%d"), modalidade, uf, municipio_ibge,
    paste(termos_normalizados, collapse = "|"),
    sep = "\n"
  )
  temporario_hash <- tempfile()
  on.exit(unlink(temporario_hash))
  writeLines(configuracao, temporario_hash, useBytes = TRUE)
  chave <- unname(tools::md5sum(temporario_hash))
  arquivo_cache <- file.path(
    cache, paste0(format(data, "%Y%m%d"), "-", modalidade, "-", chave, ".csv")
  )
  if (file.exists(arquivo_cache) && !atualizar_cache) {
    message("Usando cache: ", basename(arquivo_cache))
    return(arquivo_cache)
  }

  registros_filtrados <- list()
  pagina <- 1L
  repeat {
    registros <- ler_pagina(data, modalidade, pagina, municipio_ibge)
    Sys.sleep(0.25)
    if (length(registros) == 0) break
    for (registro in registros) {
      linha <- extrair_registro(registro, data, modalidade, municipio_ibge)
      if (!is.null(linha)) {
        registros_filtrados[[length(registros_filtrados) + 1L]] <- linha
      }
    }
    if (length(registros) < tamanho_pagina) break
    pagina <- pagina + 1L
  }

  parte <- paste0(arquivo_cache, ".part")
  if (length(registros_filtrados) == 0) {
    utils::write.csv(
      data.frame(
        numero_controle_pncp = character(), modalidade = character(),
        municipio_ibge = character(),
        orgao = character(), objeto = character(), valor_estimado = character(),
        prazo = character(), link = character(), termos_encontrados = character(),
        data_publicacao = character(), fonte = character(), data_coleta = character()
      ),
      parte, row.names = FALSE, fileEncoding = "UTF-8"
    )
  } else {
    utils::write.csv(
      do.call(rbind, registros_filtrados), parte, row.names = FALSE,
      fileEncoding = "UTF-8", na = ""
    )
  }
  if (!file.rename(parte, arquivo_cache)) {
    stop("Falha ao concluir cache PNCP: ", arquivo_cache)
  }
  arquivo_cache
}

particoes <- character()
for (data in seq(data_inicial, data_final, by = "day")) {
  for (modalidade in modalidades) {
    for (municipio_ibge in municipios_ibge) {
      particoes <- c(
        particoes, baixar_particao(data, modalidade, municipio_ibge)
      )
    }
  }
}
resultados <- lapply(particoes, function(arquivo) {
  readr::read_csv(
    arquivo, col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE, progress = FALSE
  )
})
resultado <- unique(do.call(rbind, resultados))
dir.create(dirname(saida), recursive = TRUE, showWarnings = FALSE)
readr::write_csv(resultado, saida, na = "")
message("Oportunidades gravadas em ", saida, " (", nrow(resultado), " registros).")
