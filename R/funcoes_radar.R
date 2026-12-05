`%||%` <- function(x, y) {
  if (is.null(x) || length(x) == 0) return(y)
  if (length(x) == 1 && (is.na(x) || !nzchar(x))) return(y)
  x
}

naturezas_osc <- c("3042", "3050", "3069", "3077", "3220", "3239", "3301", "3999")

normalizar_natureza <- function(x) {
  codigo <- gsub("\\D", "", x)
  gsub(" ", "0", sprintf("%04s", codigo), fixed = TRUE)
}

natureza_empresarial_elegivel <- function(natureza) {
  codigo <- normalizar_natureza(natureza)
  !is.na(codigo) &
    substr(codigo, 1, 1) == "2" &
    !codigo %in% c("2135", "2305")
}

elegivel_apoiador <- function(natureza, cnpj_basico, cnpjs_mei) {
  natureza_empresarial_elegivel(natureza) & !cnpj_basico %in% cnpjs_mei
}

selecionar_cnpjs_fornecedores_pj <- function(
  ni_fornecedor, tipo_pessoa, cnpjs_alvo
) {
  if (length(ni_fornecedor) != length(tipo_pessoa)) {
    stop("Resposta PNCP sem tipo de pessoa para cada fornecedor.")
  }
  if (any(is.na(tipo_pessoa) | !nzchar(trimws(tipo_pessoa)))) {
    stop("Resposta PNCP com tipo de pessoa ausente; não é seguro filtrar dados pessoais.")
  }
  identificadores <- normalizar_identificador(ni_fornecedor)
  tipos <- toupper(trimws(tipo_pessoa))
  alvos <- normalizar_identificador(cnpjs_alvo)
  unique(identificadores[
    tipos == "PJ" &
      grepl("^[0-9A-Z]{14}$", identificadores) &
      identificadores %in% alvos
  ])
}

decompor_numero_controle_pncp <- function(numero_controle) {
  partes <- regmatches(
    trimws(numero_controle),
    regexec("^([0-9A-Z]{14})-[0-9]+-([0-9]+)/([0-9]{4})$", trimws(numero_controle))
  )[[1]]
  if (length(partes) != 4) {
    stop("Número de controle PNCP fora do formato esperado.")
  }
  list(
    cnpj_orgao = partes[2],
    sequencial = partes[3],
    ano = partes[4]
  )
}

ler_opcoes <- function(argumentos) {
  if (length(argumentos) == 0) return(list())
  if (length(argumentos) %% 2 != 0) {
    stop("Cada parâmetro deve ter um valor.")
  }
  chaves <- argumentos[seq(1, length(argumentos), by = 2)]
  if (any(!grepl("^--[a-z-]+$", chaves))) {
    stop("Parâmetro inválido.")
  }
  opcoes <- as.list(argumentos[seq(2, length(argumentos), by = 2)])
  names(opcoes) <- sub("^--", "", chaves)
  opcoes
}

normalizar_identificador <- function(x) {
  toupper(gsub("[^A-Z0-9]", "", trimws(x)))
}

normalizar_texto <- function(x) {
  x <- iconv(x, from = "", to = "ASCII//TRANSLIT")
  toupper(gsub("[^A-Z0-9]", "", x))
}

pontuar_apoiadores <- function(
  base, cnaes_prioritarios, municipios_alvo, cnpjs_com_contratos = NULL
) {
  colunas <- c(
    "cnpj", "porte", "municipio", "uf", "cnae_principal",
    "cnae_secundario", "situacao_cadastral"
  )
  faltantes <- setdiff(colunas, names(base))
  if (length(faltantes) > 0) {
    stop("Colunas ausentes na base de apoiadores: ", paste(faltantes, collapse = ", "))
  }

  codigos_prioritarios <- unique(gsub("\\D", "", cnaes_prioritarios))
  codigos_prioritarios <- codigos_prioritarios[
    !is.na(codigos_prioritarios) & nzchar(codigos_prioritarios)
  ]
  cnaes_configurados <- length(codigos_prioritarios) > 0
  municipios_normalizados <- unique(normalizar_texto(municipios_alvo))
  contratos_verificados <- !is.null(cnpjs_com_contratos) &&
    length(cnpjs_com_contratos) > 0
  cnpjs_com_contratos <- normalizar_identificador(
    cnpjs_com_contratos %||% character()
  )

  score_porte <- ifelse(
    !is.na(base$porte) & base$porte == "03", 25L,
    ifelse(
      !is.na(base$porte) & base$porte == "02", 15L,
      ifelse(!is.na(base$porte) & base$porte == "01", 8L, 0L)
    )
  )
  score_situacao <- ifelse(
    !is.na(base$situacao_cadastral) & base$situacao_cadastral == "02",
    20L, 0L
  )
  score_localidade <- ifelse(
    normalizar_texto(base$municipio) %in% municipios_normalizados, 15L, 0L
  )
  score_cnae <- vapply(seq_len(nrow(base)), function(i) {
    codigos <- c(
      base$cnae_principal[i],
      strsplit(base$cnae_secundario[i] %||% "", "[,;|]", perl = TRUE)[[1]]
    )
    codigos <- unique(gsub("\\D", "", codigos))
    if (cnaes_configurados && any(codigos %in% codigos_prioritarios)) 30L else 0L
  }, integer(1))
  score_contratos <- ifelse(
    normalizar_identificador(base$cnpj) %in% cnpjs_com_contratos, 10L, 0L
  )

  base$score_situacao <- score_situacao
  base$score_porte <- score_porte
  base$score_cnae <- score_cnae
  base$score_localidade <- score_localidade
  base$score_contratos <- score_contratos
  base$cnaes_configurados <- cnaes_configurados
  base$contratos_verificados <- contratos_verificados
  base$score_total <- score_situacao + score_porte + score_cnae +
    score_localidade + score_contratos
  base
}
