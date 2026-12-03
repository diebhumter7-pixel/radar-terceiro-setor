source("R/funcoes_radar.R")

base <- data.frame(
  cnpj = "12.345.678/0001-AB",
  porte = "03",
  municipio = "Vespasiano",
  uf = "MG",
  cnae_principal = "6201-5/01",
  cnae_secundario = "6202-3/00; 8599-6/04",
  situacao_cadastral = "02",
  stringsAsFactors = FALSE
)

pontuado_sem_contratos <- pontuar_apoiadores(
  base,
  cnaes_prioritarios = "6201501",
  municipios_alvo = "Vespasiano",
  cnpjs_com_contratos = NULL
)
stopifnot(
  pontuado_sem_contratos$score_situacao == 20,
  pontuado_sem_contratos$score_porte == 25,
  pontuado_sem_contratos$score_cnae == 30,
  pontuado_sem_contratos$score_localidade == 15,
  pontuado_sem_contratos$score_contratos == 0,
  pontuado_sem_contratos$score_total == 90,
  !pontuado_sem_contratos$contratos_verificados
)

pontuado_com_contratos <- pontuar_apoiadores(
  base,
  cnaes_prioritarios = "8599604",
  municipios_alvo = "Vespasiano",
  cnpjs_com_contratos = "123456780001AB"
)
stopifnot(
  pontuado_com_contratos$score_cnae == 30,
  pontuado_com_contratos$score_contratos == 10,
  pontuado_com_contratos$score_total == 100,
  pontuado_com_contratos$contratos_verificados
)

stopifnot(
  "3042" %in% naturezas_osc,
  "3050" %in% naturezas_osc,
  !"3310" %in% naturezas_osc
)

stopifnot(
  identical(
    natureza_empresarial_elegivel(c("2062", "2135", "2305", "3042")),
    c(TRUE, FALSE, FALSE, FALSE)
  ),
  identical(
    elegivel_apoiador(
      c("2062", "2062"), c("00000001", "00000002"), "00000002"
    ),
    c(TRUE, FALSE)
  )
)

stopifnot(identical(
  selecionar_cnpjs_fornecedores_pj(
    c("12.345.678/0001-AB", "12345678901", "ZZ.345.678/0001-AB"),
    c("PJ", "PF", "PE"),
    c("123456780001AB", "876543210001CD")
  ),
  "123456780001AB"
))

erro_tipo_ausente <- tryCatch(
  {
    selecionar_cnpjs_fornecedores_pj("123456780001AB", NA_character_, "123456780001AB")
    FALSE
  },
  error = function(e) TRUE
)
stopifnot(erro_tipo_ausente)

controle <- decompor_numero_controle_pncp("123456780001AB-2-000043/2025")
stopifnot(
  identical(controle$cnpj_orgao, "123456780001AB"),
  identical(controle$sequencial, "000043"),
  identical(controle$ano, "2025")
)

erro_controle_invalido <- tryCatch(
  {
    decompor_numero_controle_pncp("controle-invalido")
    FALSE
  },
  error = function(e) TRUE
)
stopifnot(erro_controle_invalido)

cat("Testes de funções Radar concluídos.\n")
