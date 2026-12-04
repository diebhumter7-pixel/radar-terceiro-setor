executar <- function(script, argumentos) {
  saida <- system2(
    "Rscript",
    args = shQuote(c(script, argumentos)),
    stdout = TRUE,
    stderr = TRUE
  )
  codigo <- attr(saida, "status") %||% 0L
  if (codigo != 0L) {
    stop(paste(saida, collapse = "\n"))
  }
  invisible(saida)
}

source("R/funcoes_radar.R")

local({
  diretorio <- tempfile("radar-test-")
  dir.create(diretorio)
  on.exit(unlink(diretorio, recursive = TRUE))

  arquivo_base <- file.path(diretorio, "empresas.csv")
  arquivo_cnaes <- file.path(diretorio, "cnaes.csv")
  arquivo_municipios <- file.path(diretorio, "municipios.csv")
  arquivo_contratos <- file.path(diretorio, "contratos.csv")
  arquivo_score <- file.path(diretorio, "score.csv")

  base <- data.frame(
    cnpj = c("12345678000190", "12345678000271"),
    razao_social = c("<script>alert(1)</script>", "Empresário individual"),
    natureza_juridica = c("2062", "2135"),
    porte = c("03", "03"),
    municipio = c("Vespasiano", "Vespasiano"),
    uf = c("MG", "MG"),
    cnae_principal = c("6201-5/01", "6201-5/01"),
    cnae_secundario = c("", ""),
    situacao_cadastral = c("02", "02"),
    fonte = c("Receita Federal", "Receita Federal"),
    data_coleta = c("2026-12-03", "2026-12-03"),
    stringsAsFactors = FALSE
  )
  write.csv(base, arquivo_base, row.names = FALSE, fileEncoding = "UTF-8")
  write.csv(data.frame(cnae = "6201501"), arquivo_cnaes, row.names = FALSE)
  write.csv(data.frame(municipio = "Vespasiano"), arquivo_municipios, row.names = FALSE)
  write.csv(
    data.frame(
      cnpj = "12345678000190",
      fonte = "PNCP - contrato público",
      data_coleta = "2026-12-03"
    ),
    arquivo_contratos, row.names = FALSE
  )

  executar("R/score_apoiadores.R", c(
    "--base", arquivo_base,
    "--cnaes", arquivo_cnaes,
    "--municipios", arquivo_municipios,
    "--contratos", arquivo_contratos,
    "--saida", arquivo_score
  ))
  score <- read.csv(arquivo_score, stringsAsFactors = FALSE)
  stopifnot(
    nrow(score) == 1,
    score$cnpj == "12345678000190",
    score$score_total == 100,
    score$contratos_verificados,
    score$cnaes_configurados
  )

  perfil <- file.path(diretorio, "perfil.md")
  perguntas <- file.path(diretorio, "perguntas.csv")
  rascunho <- file.path(diretorio, "rascunho.md")
  writeLines("- **Missão:** Atender a comunidade.", perfil, useBytes = TRUE)
  write.csv(
    data.frame(campo = "Missão", pergunta = "Qual é a missão?"),
    perguntas, row.names = FALSE, fileEncoding = "UTF-8"
  )
  executar("R/gerar_rascunho_formulario.R", c(
    "--perfil", perfil,
    "--perguntas", perguntas,
    "--saida", rascunho
  ))
  stopifnot(any(grepl(
    "Atender a comunidade", readLines(rascunho, warn = FALSE), fixed = TRUE
  )))

  painel <- file.path(diretorio, "painel.html")
  executar("R/gerar_painel.R", c(
    "--apoiadores", arquivo_score,
    "--saida", painel
  ))
  html <- paste(readLines(painel, warn = FALSE), collapse = "\n")
  stopifnot(
    grepl("&lt;script&gt;", html, fixed = TRUE),
    !grepl("<script>", html, fixed = TRUE)
  )
})

local({
  diretorio <- tempfile("radar-cnpj-test-")
  dir.create(diretorio)
  on.exit(unlink(diretorio, recursive = TRUE))
  dir.create(file.path(diretorio, "R"))
  dir.create(file.path(diretorio, "data"))
  dir.create(file.path(diretorio, "brutos", "estabelecimentos"), recursive = TRUE)
  dir.create(file.path(diretorio, "brutos", "empresas"), recursive = TRUE)
  dir.create(file.path(diretorio, "brutos", "simples"), recursive = TRUE)
  dir.create(file.path(diretorio, "brutos", "municipios"), recursive = TRUE)

  file.copy("R/gerar_base_rmbh.R", file.path(diretorio, "R"))
  file.copy("R/funcoes_radar.R", file.path(diretorio, "R"))
  file.copy("data/municipios_rmbh.csv", file.path(diretorio, "data"))
  write.csv(
    data.frame(municipio = "Vespasiano"),
    file.path(diretorio, "data", "municipios_rmbh.csv"),
    row.names = FALSE
  )
  write.table(
    data.frame(codigo = "1234", municipio = "Vespasiano"),
    file.path(diretorio, "brutos", "municipios", "municipios.csv"),
    sep = ";", row.names = FALSE, col.names = FALSE, quote = FALSE
  )

  nomes_estabelecimento <- c(
    "cnpj_basico", "cnpj_ordem", "cnpj_dv", "identificador_matriz_filial",
    "nome_fantasia", "situacao_cadastral", "data_situacao_cadastral",
    "motivo_situacao_cadastral", "nome_cidade_exterior", "pais",
    "data_inicio_atividade", "cnae_fiscal_principal", "cnae_fiscal_secundaria",
    "tipo_logradouro", "logradouro", "numero", "complemento", "bairro", "cep",
    "uf", "municipio", "ddd1", "telefone1", "ddd2", "telefone2", "ddd_fax",
    "fax", "correio_eletronico", "situacao_especial", "data_situacao_especial"
  )
  estabelecimentos <- as.data.frame(
    matrix("", nrow = 3, ncol = length(nomes_estabelecimento)),
    stringsAsFactors = FALSE
  )
  names(estabelecimentos) <- nomes_estabelecimento
  estabelecimentos$cnpj_basico <- c("00000001", "00000002", "00000003")
  estabelecimentos$cnpj_ordem <- c("0001", "0001", "0001")
  estabelecimentos$cnpj_dv <- c("00", "00", "00")
  estabelecimentos$situacao_cadastral <- c("02", "02", "02")
  estabelecimentos$data_inicio_atividade <- c("20200101", "20200101", "20200101")
  estabelecimentos$cnae_fiscal_principal <- c("6201501", "6201501", "6201501")
  estabelecimentos$uf <- c("MG", "MG", "MG")
  estabelecimentos$municipio <- c("1234", "1234", "1234")
  write.table(
    estabelecimentos,
    file.path(diretorio, "brutos", "estabelecimentos", "estabelecimentos.csv"),
    sep = ";", row.names = FALSE, col.names = FALSE, quote = TRUE
  )

  empresas <- data.frame(
    cnpj_basico = c("00000001", "00000002", "00000003"),
    razao_social = c("Associacao Teste", "Empresa Teste", "MEI Teste"),
    natureza_juridica = c("3999", "2062", "2062"),
    qualificacao_responsavel = c("16", "49", "49"),
    capital_social = c("0", "10000", "1000"),
    porte = c("03", "03", "01"),
    ente_federativo_responsavel = c("", "", ""),
    stringsAsFactors = FALSE
  )
  write.table(
    empresas, file.path(diretorio, "brutos", "empresas", "empresas.csv"),
    sep = ";", row.names = FALSE, col.names = FALSE, quote = TRUE
  )
  simples <- data.frame(
    cnpj_basico = c("00000001", "00000002", "00000003"),
    opcao_simples = c("N", "S", "S"),
    data_opcao_simples = c("", "20200101", "20200101"),
    data_exclusao_simples = c("", "", ""),
    opcao_mei = c("N", "N", "S"),
    data_opcao_mei = c("", "", "20200101"),
    data_exclusao_mei = c("", "", ""),
    stringsAsFactors = FALSE
  )
  write.table(
    simples, file.path(diretorio, "brutos", "simples", "simples.csv"),
    sep = ";", row.names = FALSE, col.names = FALSE, quote = TRUE
  )

  diretorio_anterior <- getwd()
  setwd(diretorio)
  on.exit(setwd(diretorio_anterior), add = TRUE)
  arquivo_entidades <- file.path(diretorio, "entidades.csv")
  arquivo_apoiadores <- file.path(diretorio, "apoiadores.csv")
  arquivo_contatos <- file.path(diretorio, "contatos.csv")
  estabelecimentos$ddd1 <- c("31", "31", "")
  estabelecimentos$telefone1 <- c("30000001", "30000002", "")
  estabelecimentos$correio_eletronico <- c(
    "contato@osc.example", "contato@empresa.example", ""
  )
  write.table(
    estabelecimentos,
    file.path(diretorio, "brutos", "estabelecimentos", "estabelecimentos.csv"),
    sep = ";", row.names = FALSE, col.names = FALSE, quote = TRUE
  )
  executar("R/gerar_base_rmbh.R", c(
    "--estabelecimentos", file.path(diretorio, "brutos", "estabelecimentos"),
    "--empresas", file.path(diretorio, "brutos", "empresas"),
    "--municipios-rfb", file.path(diretorio, "brutos", "municipios", "municipios.csv"),
    "--simples", file.path(diretorio, "brutos", "simples"),
    "--uf", "MG",
    "--saida", arquivo_entidades,
    "--saida-apoiadores", arquivo_apoiadores,
    "--saida-contatos", arquivo_contatos
  ))
  entidades <- read.csv(arquivo_entidades, stringsAsFactors = FALSE)
  apoiadores <- read.csv(arquivo_apoiadores, stringsAsFactors = FALSE)
  contatos <- read.csv(arquivo_contatos, stringsAsFactors = FALSE)
  stopifnot(
    nrow(entidades) == 1,
    entidades$razao_social == "Associacao Teste",
    nrow(apoiadores) == 1,
    apoiadores$razao_social == "Empresa Teste",
    !any(c("telefone1", "correio_eletronico") %in% names(apoiadores)),
    !any(c("telefone_1", "email_cadastral") %in% names(entidades)),
    !any(c("telefone_1", "email_cadastral") %in% names(apoiadores)),
    nrow(contatos) == 2,
    setequal(contatos$tipo_entidade, c("OSC", "Empresa potencial apoiadora")),
    all(grepl("não verificado como canal institucional", contatos$status_contato)),
    "contato@osc.example" %in% contatos$email_cadastral,
    "contato@empresa.example" %in% contatos$email_cadastral
  )
})

cat("Testes de integração local concluídos.\n")
