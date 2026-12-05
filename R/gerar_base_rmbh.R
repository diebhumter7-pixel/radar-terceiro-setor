#!/usr/bin/env Rscript

source("R/funcoes_radar.R")

if (!requireNamespace("readr", quietly = TRUE)) {
  stop("Instale o pacote necessário com install.packages('readr').")
}

`%||%` <- function(x, y) {
  if (is.null(x) || length(x) == 0 || is.na(x) || !nzchar(x)) y else x
}

argumentos <- commandArgs(trailingOnly = TRUE)
if ("--ajuda" %in% argumentos || "-h" %in% argumentos) {
  cat(
    "Uso: Rscript R/gerar_base_rmbh.R",
    "--estabelecimentos DIR --empresas DIR --municipios-rfb CSV_OU_ZIP",
    "[--uf MG] [--municipios NOME1,NOME2|todos]",
    "[--saida data/entidades_rmbh.csv]",
    "[--saida-apoiadores CSV --simples DIR]",
    "[--saida-contatos data/contatos_cnpj_rmbh.csv]\n"
  )
  quit(status = 0)
}
if (length(argumentos) == 0) {
  stop("Informe os parâmetros necessários. Use --ajuda para ver o uso.")
}
if (length(argumentos) %% 2 != 0) {
  stop("Cada parâmetro deve ter um valor. Use --ajuda para ver o uso.")
}
chaves <- argumentos[seq(1, length(argumentos), by = 2)]
if (any(!grepl("^--[a-z-]+$", chaves))) {
  stop("Parâmetro inválido. Use --ajuda para ver o uso.")
}
opcoes <- as.list(argumentos[seq(2, length(argumentos), by = 2)])
names(opcoes) <- sub("^--", "", chaves)

obrigatorias <- c("estabelecimentos", "empresas", "municipios-rfb")
faltantes <- setdiff(obrigatorias, names(opcoes))
if (length(faltantes) > 0) {
  stop("Faltam parâmetros: ", paste(paste0("--", faltantes), collapse = ", "))
}

diretorio_estabelecimentos <- opcoes$estabelecimentos
diretorio_empresas <- opcoes$empresas
arquivo_municipios <- opcoes[["municipios-rfb"]]
uf <- toupper(opcoes$uf %||% "MG")
saida <- opcoes$saida %||% "data/entidades_rmbh.csv"
saida_apoiadores <- opcoes[["saida-apoiadores"]]
saida_contatos <- opcoes[["saida-contatos"]]
tamanho_lote <- 100000L
if (!grepl("^[A-Z]{2}$", uf)) stop("Informe uma UF com duas letras.")
if (!is.null(saida_apoiadores) && is.null(opcoes$simples)) {
  stop("Para gerar a base de apoiadores, informe também --simples DIR.")
}

normalizar_nome <- function(x) {
  x <- iconv(x, from = "", to = "ASCII//TRANSLIT")
  toupper(gsub("[^A-Z0-9]", "", x))
}

hash_texto <- function(x) {
  temporario <- tempfile()
  on.exit(unlink(temporario))
  writeLines(x, temporario, useBytes = TRUE)
  unname(tools::md5sum(temporario))
}

preencher_esquerda <- function(x, largura) {
  paste0(strrep("0", pmax(0, largura - nchar(x))), x)
}

listar_fontes <- function(diretorio) {
  if (!dir.exists(diretorio)) stop("Diretório inexistente: ", diretorio)
  arquivos <- list.files(
    diretorio, pattern = "\\.(csv|zip)$", full.names = TRUE,
    recursive = TRUE, ignore.case = TRUE
  )
  if (length(arquivos) == 0) stop("Nenhum CSV ou ZIP encontrado em: ", diretorio)
  arquivos
}

itens_csv <- function(arquivo) {
  if (grepl("\\.zip$", arquivo, ignore.case = TRUE)) {
    conteudo <- utils::unzip(arquivo, list = TRUE)$Name
    conteudo <- conteudo[!grepl("/$", conteudo)]
    if (length(conteudo) == 0) stop("ZIP sem arquivo de dados: ", arquivo)
    lapply(conteudo, function(membro) list(arquivo = arquivo, membro = membro))
  } else {
    list(list(arquivo = arquivo, membro = NULL))
  }
}

abrir_fonte <- function(item) {
  if (is.null(item$membro)) item$arquivo else unz(item$arquivo, item$membro, open = "r")
}

ler_municipios_rfb <- function(arquivo) {
  itens <- itens_csv(arquivo)
  if (length(itens) != 1) {
    stop("A tabela de municípios deve conter exatamente um CSV.")
  }
  fonte <- abrir_fonte(itens[[1]])
  if (!is.character(fonte)) on.exit(if (isOpen(fonte)) close(fonte))
  tabela <- readr::read_delim(
    fonte, delim = ";", col_names = c("codigo_rfb", "municipio"),
    col_types = readr::cols(.default = readr::col_character()),
    locale = readr::locale(encoding = "Latin1"), trim_ws = TRUE,
    show_col_types = FALSE, progress = FALSE
  )
  if (!all(c("codigo_rfb", "municipio") %in% names(tabela))) {
    stop("[CONFERIR] Tabela municipal fora do formato esperado (código;nome).")
  }
  tabela$codigo_rfb <- trimws(tabela$codigo_rfb)
  tabela$nome_normalizado <- normalizar_nome(tabela$municipio)
  tabela
}

arquivo_municipios_rmbh <- "data/municipios_rmbh.csv"
municipios_rmbh <- read.csv(
  arquivo_municipios_rmbh, stringsAsFactors = FALSE, fileEncoding = "UTF-8"
)
municipios_rfb <- ler_municipios_rfb(arquivo_municipios)
municipios_opcao <- opcoes[["municipios"]]
if (is.null(municipios_opcao)) {
  nomes_selecionados <- municipios_rmbh$municipio
} else if (tolower(municipios_opcao) == "todos") {
  nomes_selecionados <- municipios_rfb$municipio
} else {
  nomes_selecionados <- trimws(strsplit(municipios_opcao, ",", fixed = TRUE)[[1]])
}
idx_rfb <- match(
  normalizar_nome(nomes_selecionados), municipios_rfb$nome_normalizado
)
if (anyNA(idx_rfb)) {
  stop(
    "[CONFERIR] Municípios não encontrados na tabela da Receita: ",
    paste(nomes_selecionados[is.na(idx_rfb)], collapse = ", ")
  )
}
municipios_alvo <- municipios_rfb[idx_rfb, , drop = FALSE]
codigos_municipais <- unique(municipios_alvo$codigo_rfb)
escopo <- hash_texto(paste(
  c(
    uf, sort(codigos_municipais),
    if (!is.null(saida_contatos)) "com-contatos" else "sem-contatos"
  ),
  collapse = "\n"
))

nomes_estabelecimento <- c(
  "cnpj_basico", "cnpj_ordem", "cnpj_dv", "identificador_matriz_filial",
  "nome_fantasia", "situacao_cadastral", "data_situacao_cadastral",
  "motivo_situacao_cadastral", "nome_cidade_exterior", "pais",
  "data_inicio_atividade", "cnae_fiscal_principal", "cnae_fiscal_secundaria",
  "tipo_logradouro", "logradouro", "numero", "complemento", "bairro", "cep",
  "uf", "municipio", "ddd1", "telefone1", "ddd2", "telefone2", "ddd_fax",
  "fax", "correio_eletronico", "situacao_especial", "data_situacao_especial"
)
colunas_contato <- c(
  "nome_fantasia", "ddd1", "telefone1", "ddd2", "telefone2",
  "correio_eletronico"
)
colunas_candidatas <- c(
  "cnpj_basico", "cnpj_ordem", "cnpj_dv", "situacao_cadastral",
  "data_inicio_atividade", "cnae_fiscal_principal",
  "cnae_fiscal_secundaria", "uf", "municipio",
  if (!is.null(saida_contatos)) colunas_contato
)
cache_estabelecimentos <- file.path(
  "data/.cache/estabelecimentos/v3", escopo
)
dir.create(cache_estabelecimentos, recursive = TRUE, showWarnings = FALSE)

processar_estabelecimento <- function(item) {
  info <- file.info(item$arquivo)
  chave <- hash_texto(paste(
    normalizePath(item$arquivo), item$membro %||% "",
    info$size, as.numeric(info$mtime), escopo, sep = "\n"
  ))
  final <- file.path(cache_estabelecimentos, paste0(chave, ".csv"))
  if (file.exists(final)) {
    message("Já processado: ", basename(item$arquivo))
    return(invisible(NULL))
  }
  parcial <- paste0(final, ".part")
  unlink(parcial)
  fonte <- abrir_fonte(item)
  if (!is.character(fonte)) on.exit(if (isOpen(fonte)) close(fonte))
  callback <- function(x, pos) {
    indices <- which(
      x$situacao_cadastral == "02" &
        toupper(x$uf) == uf &
        x$municipio %in% codigos_municipais
    )
    x <- x[indices, colunas_candidatas, drop = FALSE]
    if (nrow(x) > 0) {
      write.table(
        x, parcial, sep = ",", row.names = FALSE,
        col.names = !file.exists(parcial), append = file.exists(parcial),
        qmethod = "double", na = "", fileEncoding = "UTF-8"
      )
    }
  }
  readr::read_delim_chunked(
    fonte, callback = callback, chunk_size = tamanho_lote, delim = ";",
    col_names = nomes_estabelecimento,
    col_types = readr::cols(.default = readr::col_character()),
    locale = readr::locale(encoding = "Latin1"), trim_ws = TRUE,
    progress = FALSE
  )
  if (!file.exists(parcial)) {
    vazio <- as.data.frame(setNames(
      replicate(length(colunas_candidatas), character(), simplify = FALSE),
      colunas_candidatas
    ))
    utils::write.csv(vazio, parcial, row.names = FALSE)
  }
  if (!file.rename(parcial, final)) stop("Falha ao concluir lote: ", item$arquivo)
}

itens_estabelecimentos <- unlist(
  lapply(listar_fontes(diretorio_estabelecimentos), itens_csv),
  recursive = FALSE
)
invisible(lapply(itens_estabelecimentos, processar_estabelecimento))
partes_estabelecimentos <- list.files(
  cache_estabelecimentos, pattern = "\\.csv$", full.names = TRUE
)
if (length(partes_estabelecimentos) == 0) {
  stop("Nenhum estabelecimento ativo encontrado nos municípios selecionados.")
}
candidatas <- do.call(rbind, lapply(partes_estabelecimentos, function(arquivo) {
  readr::read_csv(
    arquivo, col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE, progress = FALSE
  )
}))
raizes <- unique(candidatas$cnpj_basico)
raizes <- raizes[!is.na(raizes) & nzchar(raizes)]
if (length(raizes) == 0) {
  stop("Nenhum estabelecimento ativo encontrado para os municípios selecionados.")
}

cache_empresas <- file.path(
  "data/.cache/empresas", escopo,
  hash_texto(paste(sort(raizes), collapse = "\n"))
)
dir.create(cache_empresas, recursive = TRUE, showWarnings = FALSE)
nomes_empresa <- c(
  "cnpj_basico", "razao_social", "natureza_juridica",
  "qualificacao_responsavel", "capital_social", "porte",
  "ente_federativo_responsavel"
)
processar_empresa <- function(item) {
  info <- file.info(item$arquivo)
  chave <- hash_texto(paste(
    normalizePath(item$arquivo), item$membro %||% "",
    info$size, as.numeric(info$mtime), sep = "\n"
  ))
  final <- file.path(cache_empresas, paste0(chave, ".csv"))
  if (file.exists(final)) return(invisible(NULL))
  parcial <- paste0(final, ".part")
  unlink(parcial)
  fonte <- abrir_fonte(item)
  if (!is.character(fonte)) on.exit(if (isOpen(fonte)) close(fonte))
  callback <- function(x, pos) {
    x <- x[x$cnpj_basico %in% raizes, nomes_empresa, drop = FALSE]
    if (nrow(x) > 0) {
      write.table(
        x, parcial, sep = ",", row.names = FALSE,
        col.names = !file.exists(parcial), append = file.exists(parcial),
        qmethod = "double", na = "", fileEncoding = "UTF-8"
      )
    }
  }
  readr::read_delim_chunked(
    fonte, callback = callback, chunk_size = tamanho_lote, delim = ";",
    col_names = nomes_empresa,
    col_types = readr::cols(.default = readr::col_character()),
    locale = readr::locale(encoding = "Latin1"), trim_ws = TRUE,
    progress = FALSE
  )
  if (!file.exists(parcial)) {
    vazio <- as.data.frame(setNames(
      replicate(length(nomes_empresa), character(), simplify = FALSE),
      nomes_empresa
    ))
    utils::write.csv(vazio, parcial, row.names = FALSE)
  }
  if (!file.rename(parcial, final)) stop("Falha ao concluir lote: ", item$arquivo)
}

itens_empresas <- unlist(
  lapply(listar_fontes(diretorio_empresas), itens_csv),
  recursive = FALSE
)
invisible(lapply(itens_empresas, processar_empresa))
partes_empresas_cache <- list.files(
  cache_empresas, pattern = "\\.csv$", full.names = TRUE
)
empresas <- do.call(rbind, lapply(partes_empresas_cache, function(arquivo) {
  readr::read_csv(
    arquivo, col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE, progress = FALSE
  )
}))
if (is.null(empresas) || nrow(empresas) == 0) {
  stop("Não foi possível localizar os cadastros empresariais das entidades.")
}

empresas$natureza_juridica <- gsub("\\D", "", empresas$natureza_juridica)
empresas$natureza_juridica <- paste0(
  strrep("0", pmax(0, 4 - nchar(empresas$natureza_juridica))),
  empresas$natureza_juridica
)
empresas_completas <- empresas
contatos <- list()

formatar_telefone <- function(ddd, telefone) {
  ddd[is.na(ddd)] <- ""
  telefone[is.na(telefone)] <- ""
  ddd <- trimws(ddd)
  telefone <- trimws(telefone)
  ifelse(
    nzchar(telefone) & nzchar(ddd),
    paste0("(", ddd, ") ", telefone),
    telefone
  )
}

montar_contatos <- function(base, tipo_entidade) {
  email <- ifelse(
    is.na(base$correio_eletronico), "", trimws(base$correio_eletronico)
  )
  data.frame(
    cnpj = base$cnpj,
    tipo_entidade = tipo_entidade,
    razao_social = base$razao_social,
    nome_fantasia = base$nome_fantasia,
    municipio = base$municipio,
    uf = base$uf,
    telefone_1 = formatar_telefone(base$ddd1, base$telefone1),
    telefone_2 = formatar_telefone(base$ddd2, base$telefone2),
    email_cadastral = tolower(email),
    fonte_contato = "Receita Federal - Dados Abertos do CNPJ",
    status_contato = "Cadastral; não verificado como canal institucional",
    data_coleta = format(Sys.Date(), "%Y-%m-%d"),
    stringsAsFactors = FALSE
  )
}

if (!is.null(saida_apoiadores)) {
  raizes_apoiadores <- unique(candidatas$cnpj_basico)
  cache_simples <- file.path("data/.cache/simples", escopo)
  dir.create(cache_simples, recursive = TRUE, showWarnings = FALSE)
  nomes_simples <- c(
    "cnpj_basico", "opcao_simples", "data_opcao_simples",
    "data_exclusao_simples", "opcao_mei", "data_opcao_mei",
    "data_exclusao_mei"
  )

  processar_simples <- function(item) {
    info <- file.info(item$arquivo)
    chave <- hash_texto(paste(
      normalizePath(item$arquivo), item$membro %||% "",
      info$size, as.numeric(info$mtime), escopo, sep = "\n"
    ))
    final <- file.path(cache_simples, paste0(chave, ".csv"))
    if (file.exists(final)) return(invisible(NULL))
    parcial <- paste0(final, ".part")
    unlink(parcial)
    fonte <- abrir_fonte(item)
    if (!is.character(fonte)) on.exit(if (isOpen(fonte)) close(fonte))
    callback <- function(x, pos) {
      x <- x[
        x$cnpj_basico %in% raizes_apoiadores,
        c("cnpj_basico", "opcao_mei"), drop = FALSE
      ]
      if (nrow(x) > 0) {
        write.table(
          x, parcial, sep = ",", row.names = FALSE,
          col.names = !file.exists(parcial), append = file.exists(parcial),
          qmethod = "double", na = "", fileEncoding = "UTF-8"
        )
      }
    }
    readr::read_delim_chunked(
      fonte, callback = callback, chunk_size = tamanho_lote, delim = ";",
      col_names = nomes_simples,
      col_types = readr::cols(.default = readr::col_character()),
      locale = readr::locale(encoding = "Latin1"), trim_ws = TRUE,
      progress = FALSE
    )
    if (!file.exists(parcial)) {
      utils::write.csv(
        data.frame(cnpj_basico = character(), opcao_mei = character()),
        parcial, row.names = FALSE
      )
    }
    if (!file.rename(parcial, final)) stop("Falha ao concluir lote Simples: ", item$arquivo)
  }

  itens_simples <- unlist(
    lapply(listar_fontes(opcoes$simples), itens_csv),
    recursive = FALSE
  )
  invisible(lapply(itens_simples, processar_simples))
  partes_simples <- list.files(
    cache_simples, pattern = "\\.csv$", full.names = TRUE
  )
  simples <- do.call(rbind, lapply(partes_simples, function(arquivo) {
    readr::read_csv(
      arquivo, col_types = readr::cols(.default = readr::col_character()),
      show_col_types = FALSE, progress = FALSE
    )
  }))
  simples <- unique(simples)
  if (anyDuplicated(simples$cnpj_basico)) {
    stop("[CONFERIR] Há mais de um registro Simples por CNPJ básico.")
  }
  raizes_sem_status_mei <- setdiff(
    raizes_apoiadores, simples$cnpj_basico
  )
  if (length(raizes_sem_status_mei) > 0) {
    stop(
      "[CONFERIR] A tabela Simples não contém opção MEI para ",
      length(raizes_sem_status_mei), " CNPJs da área."
    )
  }
  mei <- simples$cnpj_basico[simples$opcao_mei == "S"]

  base_apoiadores <- merge(candidatas, empresas_completas, by = "cnpj_basico")
  base_apoiadores <- base_apoiadores[
    elegivel_apoiador(
      base_apoiadores$natureza_juridica,
      base_apoiadores$cnpj_basico,
      mei
    ),
    , drop = FALSE
  ]
  municipios_apoiadores <- municipios_rfb$municipio[
    match(base_apoiadores$municipio, municipios_rfb$codigo_rfb)
  ]
  base_apoiadores$cnpj <- paste0(
    preencher_esquerda(base_apoiadores$cnpj_basico, 8),
    preencher_esquerda(base_apoiadores$cnpj_ordem, 4),
    preencher_esquerda(base_apoiadores$cnpj_dv, 2)
  )
  base_apoiadores$municipio <- municipios_apoiadores
  if (!is.null(saida_contatos)) {
    contatos[[length(contatos) + 1L]] <- montar_contatos(
      base_apoiadores, "Empresa potencial apoiadora"
    )
  }
  base_apoiadores$fonte <- "Receita Federal - Dados Abertos do CNPJ"
  base_apoiadores$data_coleta <- format(Sys.Date(), "%Y-%m-%d")
  base_apoiadores <- unique(base_apoiadores[, c(
    "cnpj", "razao_social", "natureza_juridica", "porte", "municipio", "uf",
    "cnae_fiscal_principal", "cnae_fiscal_secundaria", "situacao_cadastral",
    "fonte", "data_coleta"
  )])
  names(base_apoiadores)[
    names(base_apoiadores) == "cnae_fiscal_principal"
  ] <- "cnae_principal"
  names(base_apoiadores)[
    names(base_apoiadores) == "cnae_fiscal_secundaria"
  ] <- "cnae_secundario"
  base_apoiadores <- base_apoiadores[
    order(base_apoiadores$municipio, base_apoiadores$cnpj), ,
    drop = FALSE
  ]
  dir.create(dirname(saida_apoiadores), recursive = TRUE, showWarnings = FALSE)
  utils::write.csv(
    base_apoiadores, saida_apoiadores, row.names = FALSE,
    fileEncoding = "UTF-8"
  )
  message(
    "Base de apoiadores gravada em ", saida_apoiadores,
    " (", nrow(base_apoiadores), " estabelecimentos)."
  )
}

## Códigos classificados como OSC neste projeto; ver docs/FONTES.md.
## O código 3301 é mantido para registros na classificação anterior.
## O código 3310 não é incluído: a CONCLA o classifica como condomínio.
naturezas_terceiro_setor <- naturezas_osc
empresas <- empresas[
  empresas$natureza_juridica %in% naturezas_terceiro_setor,
  , drop = FALSE
]
if (nrow(empresas) == 0) {
  stop("Nenhuma natureza jurídica configurada foi encontrada. [CONFERIR] códigos.")
}

resultado <- merge(candidatas, empresas, by = "cnpj_basico")
municipios_saida <- municipios_rfb$municipio[
  match(resultado$municipio, municipios_rfb$codigo_rfb)
]
resultado$cnpj <- paste0(
  preencher_esquerda(resultado$cnpj_basico, 8),
  preencher_esquerda(resultado$cnpj_ordem, 4),
  preencher_esquerda(resultado$cnpj_dv, 2)
)
resultado$municipio <- municipios_saida
if (!is.null(saida_contatos)) {
  contatos[[length(contatos) + 1L]] <- montar_contatos(resultado, "OSC")
}
resultado$fonte <- "Receita Federal - Dados Abertos do CNPJ"
resultado$data_coleta <- format(Sys.Date(), "%Y-%m-%d")
resultado <- resultado[, c(
  "cnpj", "razao_social", "natureza_juridica", "municipio", "uf",
  "cnae_fiscal_principal", "situacao_cadastral", "data_inicio_atividade",
  "fonte", "data_coleta"
)]
names(resultado)[names(resultado) == "cnae_fiscal_principal"] <- "cnae_principal"
names(resultado)[names(resultado) == "data_inicio_atividade"] <- "data_abertura"
resultado <- unique(resultado)
resultado <- resultado[order(resultado$municipio, resultado$cnpj), ]

dir.create(dirname(saida), recursive = TRUE, showWarnings = FALSE)
utils::write.csv(resultado, saida, row.names = FALSE, fileEncoding = "UTF-8")
message("Base gravada em ", saida, " (", nrow(resultado), " entidades).")

if (!is.null(saida_contatos)) {
  contatos <- unique(do.call(rbind, contatos))
  contatos <- contatos[
    order(contatos$tipo_entidade, contatos$municipio, contatos$cnpj), ,
    drop = FALSE
  ]
  dir.create(dirname(saida_contatos), recursive = TRUE, showWarnings = FALSE)
  readr::write_csv(contatos, saida_contatos, na = "")
  message(
    "Contatos cadastrais gravados em ", saida_contatos, " (",
    nrow(contatos), " registros; não verificados como institucionais)."
  )
}
