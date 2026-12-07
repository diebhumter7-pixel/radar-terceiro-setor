# Radar de Editais v3 - Associacao Nossa Cidade (ANC)
# Le listas publicas de editais abertos e o Google Noticias, e grava CSVs na pasta dados/.
# Cada linha registra a origem e a data da busca. Nada aqui inscreve ninguem.
# Pacotes: xml2, rvest, dplyr, stringr, readr, purrr, tibble

suppressPackageStartupMessages({
  library(xml2); library(rvest); library(dplyr)
  library(stringr); library(readr); library(purrr); library(tibble)
})

hoje <- Sys.Date()
pasta <- "saida"
dir.create(pasta, showWarnings = FALSE)
log_txt <- file.path(pasta, "log.txt")
cat(sprintf("Inicio %s\n", Sys.time()), file = log_txt)
anota <- function(...) cat(sprintf(...), "\n", file = log_txt, append = TRUE)

ler_html <- function(url) {
  tryCatch({
    Sys.sleep(1.5)
    read_html(url, options = c("RECOVER", "NOERROR", "NOBLANKS"))
  }, error = function(e) {
    anota("FALHOU %s: %s", url, conditionMessage(e))
    NULL
  })
}

limpa <- function(x) str_squish(str_replace_all(x, "\u00a0", " "))

# ---------- Fonte 1: Capitaai (listas de editais abertos) ----------
cats_capitaai <- c("para-ong", "assistencia-social", "meio-ambiente",
                   "educacao", "cultura", "saude")

ler_capitaai <- function(cat) {
  url <- paste0("https://capitaai.com.br/editais-abertos/", cat)
  pg <- ler_html(url)
  if (is.null(pg)) return(tibble())
  cards <- pg |> html_elements("a[href*='/captacao/']")
  cards <- cards[!is.na(html_element(cards, "h3"))]
  if (length(cards) == 0) {
    anota("Capitaai %s: 0 cards (pagina mudou?)", cat)
    return(tibble())
  }
  map_dfr(cards, function(a) {
    ps <- a |> html_elements("p") |> html_text2() |> limpa()
    sp <- a |> html_elements("span") |> html_text2() |> limpa()
    txt <- limpa(html_text2(a))
    tibble(
      fonte = paste0("Capitaai - ", cat),
      origem = "Robo R (lista Capitaai)",
      titulo = limpa(html_text2(html_element(a, "h3"))),
      quem_oferece = ps[1],
      aceita = str_remove(ps[str_detect(ps, "^Aceita")][1], "^Aceita:\\s*"),
      prazo_txt = str_remove(sp[str_detect(sp, "^Prazo")][1], "^Prazo:\\s*"),
      valor_txt = str_extract(txt, "R\\$\\s?[0-9.,]+(\\s?(mil|milh\\S+))?"),
      link = paste0("https://capitaai.com.br", html_attr(a, "href")),
      trecho = txt
    )
  })
}

# ---------- Fonte 2: Capta (ISPN) ----------
ler_capta <- function() {
  url <- "https://capta.org.br/fontes-de-financiamento/oportunidades/"
  pg <- ler_html(url)
  if (is.null(pg)) return(tibble())
  nos <- pg |> html_elements(xpath = "//div[contains(@class,'post')]//*[self::h3 or self::p]")
  itens <- list(); atual <- NULL
  for (n in nos) {
    tag <- xml_name(n)
    txt <- limpa(html_text2(n))
    if (tag == "h3" && nchar(txt) > 8) {
      if (!is.null(atual)) itens[[length(itens) + 1]] <- atual
      lk <- html_attr(html_element(n, "a"), "href")
      atual <- list(titulo = txt, link = lk, texto = "")
    } else if (!is.null(atual) && nchar(txt) > 0) {
      atual$texto <- paste(atual$texto, txt)
      if (is.na(atual$link)) atual$link <- html_attr(html_element(n, "a"), "href")
    }
  }
  if (!is.null(atual)) itens[[length(itens) + 1]] <- atual
  itens <- itens[!str_detect(map_chr(itens, "titulo"), "GUIA DE ELABORA|Oportunidades e editais")]
  if (length(itens) == 0) {
    anota("Capta: 0 itens (pagina mudou?)")
    return(tibble())
  }
  map_dfr(itens, function(i) tibble(
    fonte = "Capta (ISPN)",
    origem = "Robo R (lista Capta)",
    titulo = i$titulo,
    quem_oferece = NA_character_,
    aceita = NA_character_,
    prazo_txt = str_extract(i$texto, "(?i)(até|inscrições até)[^.]{0,40}?\\d{2}/\\d{2}/\\d{4}|fluxo contínuo|contínu[ao]"),
    valor_txt = str_extract(i$texto, "R\\$\\s?[0-9.,]+(\\s?(mil|milh\\S+))?"),
    link = i$link,
    trecho = substr(i$texto, 1, 400)
  ))
}

# ---------- Fonte 3: Google Noticias ----------
temas <- c("resiliência climática", "meio ambiente", "migrantes", "pessoa idosa",
           "pessoa com deficiência", "educação", "juventude", "cultura",
           "assistência social", "desenvolvimento comunitário", "fortalecimento institucional")
tipos <- c("edital inscrições abertas organizações da sociedade civil",
           "chamada pública fundo apoio projetos comunitários")
consultas <- expand.grid(tema = temas, tipo = tipos, stringsAsFactors = FALSE)
consultas$q <- paste(consultas$tipo, consultas$tema, "Minas Gerais")

ler_gnews <- function(q) {
  url <- paste0("https://news.google.com/rss/search?q=", utils::URLencode(q, reserved = TRUE),
                "&hl=pt-BR&gl=BR&ceid=BR:pt-419")
  Sys.sleep(1.5)
  doc <- tryCatch(read_xml(url), error = function(e) { anota("GNews falhou: %s", q); NULL })
  if (is.null(doc)) return(tibble())
  it <- xml_find_all(doc, "//item")
  if (length(it) == 0) return(tibble())
  tibble(
    fonte = "Google Noticias",
    origem = "Robo R (Google Noticias)",
    titulo = xml_text(xml_find_first(it, "title")),
    quem_oferece = NA_character_, aceita = NA_character_,
    prazo_txt = NA_character_, valor_txt = NA_character_,
    link = xml_text(xml_find_first(it, "link")),
    trecho = xml_text(xml_find_first(it, "pubDate"))
  )
}

# ---------- Rodar ----------
cap <- map_dfr(cats_capitaai, ler_capitaai); anota("Capitaai: %d itens", nrow(cap))
cpt <- ler_capta();                           anota("Capta: %d itens", nrow(cpt))
gn  <- map_dfr(consultas$q, ler_gnews);       anota("Google Noticias: %d itens", nrow(gn))

todos <- bind_rows(cap, cpt, gn) |>
  mutate(data_busca = format(hoje), titulo = limpa(titulo)) |>
  filter(!is.na(titulo), nchar(titulo) > 6)

# prazo como data, quando existir
todos <- todos |>
  mutate(
    prazo_data = as.Date(str_extract(prazo_txt, "\\d{2}/\\d{2}/\\d{4}"), format = "%d/%m/%Y"),
    continuo = str_detect(coalesce(prazo_txt, ""), "(?i)contínu"),
    situacao = case_when(
      !is.na(prazo_data) & prazo_data < hoje ~ "Encerrado",
      !is.na(prazo_data) | continuo ~ "Aberto (a conferir)",
      TRUE ~ "A conferir"
    )
  )

# aderencia aos temas da ANC e ao territorio
outro_rx <- "(?i)\\b(acre|alagoas|amap[áa]|amazonas|bahia|cear[áa]|distrito federal|esp[íi]rito santo|goi[áa]s|maranh[ãa]o|mato grosso|para[íi]ba|paran[áa]|pernambuco|piau[íi]|rio de janeiro|rio grande do|rond[ôo]nia|roraima|santa catarina|s[ãa]o paulo|sergipe|tocantins)\\b|NIH|RFA-|NSF|USAID|United States|Horizon Europe|Faperj|Fapesp"
sigla_rx <- "[-/]\\s?(AC|AL|AP|AM|BA|CE|DF|ES|GO|MA|MT|MS|PA|PB|PR|PE|PI|RJ|RN|RS|RO|RR|SC|SP|SE|TO)\\b"
tema_rx <- "(?i)clim|ambient|migrant|idos|defici|educa|jovem|juventude|cultur|assist|comunit|institucional|brumadinho|cidade|territ"
todos <- todos |>
  mutate(
    texto_busca = paste(titulo, quem_oferece, trecho),
    tema_anc = str_detect(texto_busca, tema_rx),
    escopo = case_when(
      str_detect(texto_busca, "(?i)minas gerais|\\bMG\\b|belo horizonte|vespasiano|contagem|betim|brumadinho|RMBH") ~ "MG/RMBH",
      str_detect(texto_busca, outro_rx) | str_detect(texto_busca, sigla_rx) ~ "Outro estado/país",
      str_detect(texto_busca, "(?i)todo o brasil|nacional|todo território") ~ "Brasil",
      TRUE ~ "Nacional (a conferir)"
    ),
    ja_na_lista_anc = FALSE
  ) |>
  select(-texto_busca)

# remove repetidos pelo link e pelo titulo normalizado
todos <- todos |>
  mutate(chave = str_to_lower(str_replace_all(titulo, "[^[:alnum:]]", ""))) |>
  distinct(link, .keep_all = TRUE) |>
  distinct(chave, .keep_all = TRUE) |>
  select(-chave)

# so o que serve para a lista: aberto ou a conferir, de fonte de edital, e do territorio certo
abertos <- todos |>
  filter(situacao != "Encerrado", fonte != "Google Noticias", escopo != "Outro estado/país") |>
  arrange(desc(tema_anc), escopo, prazo_data)
pistas <- todos |> filter(fonte == "Google Noticias", tema_anc, escopo != "Outro estado/país")

saida_planilha <- function(d) d |>
  transmute(Edital = titulo, `Quem oferece` = quem_oferece, `Situação` = situacao,
            Prazo = prazo_txt, Valor = valor_txt, Escopo = escopo,
            `Tema da ANC` = if_else(tema_anc, "Sim", "Não"),
            Origem = origem, `Data da busca` = data_busca, Link = link)
dir.create("dados", showWarnings = FALSE)
write_csv(saida_planilha(abertos), "dados/editais_abertos.csv")
write_csv(saida_planilha(pistas),  "dados/pistas_noticias.csv")
resumo <- todos |> count(fonte, situacao, name = "n")
write_csv(resumo, "dados/resumo_fontes.csv")
anota("Total %d; abertos ou a conferir %d; pistas de noticias %d", nrow(todos), nrow(abertos), nrow(pistas))
anota("Fim %s", Sys.time())
print(resumo, n = 40)
