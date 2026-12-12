# Generates _publications.md: references.bib grouped by year (newest first).
# Run automatically before render (see pre-render in _quarto.yml).
library(jsonlite)

pandoc <- function(...) system2("quarto", c("pandoc", ...), stdout = TRUE, stderr = FALSE)

csl <- pandoc("-f", "bibtex", "-t", "csljson", "references.bib") |> paste(collapse = "\n") |> fromJSON(simplifyVector = FALSE)
year <- vapply(csl, \(x) as.character(x$issued$`date-parts`[[1]][[1]] %||% "n.d."), "")
id <- vapply(csl, `[[`, "", "id")

out <- character()
for (y in sort(unique(year), decreasing = TRUE)) {
  tmp <- tempfile(fileext = ".md")
  writeLines(c("---", "bibliography: references.bib", "csl: apa.csl",
               paste0("nocite: '", paste0("@", id[year == y], collapse = " "), "'"),
               "---", "", "::: {#refs}", ":::"), tmp)
  body <- pandoc("--citeproc", "-f", "markdown", "-t", "markdown", "--wrap=none", tmp)
  body <- body[!body %in% c("---", "")] |> paste(collapse = "\n\n")
  # drop the wrapping div markers emitted by citeproc
  body <- gsub(":::+[^\n]*", "", body)
  out <- c(out, paste0("## ", y, " {#sec-", y, "}"), "", trimws(body), "")
}
writeLines(out, "_publications.md")
