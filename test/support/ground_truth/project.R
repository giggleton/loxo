# Writes test/fixtures/project.exs, the points the projection tests expect, from PROJ itself
# through R's sf. Run it from the repository root, in Giggly's R image with sf:
#
#   docker run --rm --user "$(id -u):$(id -g)" -v "$PWD":/work -w /work \
#     giggly-r:ggplot2-4.0.3-sf Rscript test/support/ground_truth/project.R
#
# Each case is a pair of coordinate systems, as loxodrome is given them, and the points carried
# from one to the other by sf_project(), longitude before latitude; a point PROJ cannot project
# comes back infinite (keep = TRUE), written nil. Every double is written in 17 digits, which read
# back exactly.

suppressMessages(library(sf))

cities <- rbind(
  c(-79.0, 35.5), c(0.0, 0.0), c(139.69, 35.69), c(-122.4, 37.8), c(-0.1276, 51.5072),
  c(-3.19, 55.95), c(2.35, 48.86), c(151.21, -33.87)
)

cases <- list(
  list(name = "web_mercator", from = 4326, to = 3857, points = cities),
  list(name = "us_albers", from = 4326, to = 5070, points = cities[c(1, 4), ]),
  list(name = "british_national_grid", from = 4326, to = 27700, points = cities[5:6, ]),
  list(name = "lambert_93", from = 4326, to = 2154, points = cities[7, , drop = FALSE]),
  list(name = "orthographic", from = 4326, to = "+proj=ortho +lon_0=-80",
       points = rbind(c(-79.0, 35.5), c(120.0, 35.0)))
)

system_text <- function(system) {
  if (is.numeric(system)) paste0("EPSG:", system) else system
}

elixir_system <- function(system) {
  if (is.numeric(system)) grouped(as.character(system)) else paste0('"', system, '"')
}

# A number as Elixir writes it: 17 digits, its whole part grouped in threes by underscores past
# four digits, as credo asks of a literal.
grouped <- function(digits) {
  if (nchar(digits) <= 4) return(digits)
  groups <- character(0)
  while (nchar(digits) > 3) {
    groups <- c(substr(digits, nchar(digits) - 2, nchar(digits)), groups)
    digits <- substr(digits, 1, nchar(digits) - 3)
  }
  paste(c(digits, groups), collapse = "_")
}

number <- function(value) {
  if (!is.finite(value)) return("nil")
  text <- sprintf("%.17g", value)
  sign <- if (startsWith(text, "-")) "-" else ""
  parts <- strsplit(sub("^-", "", text), ".", fixed = TRUE)[[1]]
  paste0(sign, grouped(parts[1]), if (length(parts) > 1) paste0(".", parts[2]) else "")
}

pair <- function(row) {
  if (all(is.finite(row))) sprintf("{%s, %s}", number(row[1]), number(row[2])) else "nil"
}

lines <- c(
  "# Written by test/support/ground_truth/project.R from PROJ 9.8.1 through R's sf; never by hand.",
  "["
)
for (case in cases) {
  projected <- sf_project(system_text(case$from), system_text(case$to), case$points, keep = TRUE)
  lines <- c(lines,
    sprintf("  %%{name: :%s, from: %s, to: %s,", case$name, elixir_system(case$from),
            elixir_system(case$to)),
    sprintf("    points: [%s],", paste(apply(case$points, 1, pair), collapse = ", ")),
    sprintf("    projected: [%s]},", paste(apply(projected, 1, pair), collapse = ", ")))
  if (is.numeric(case$to)) {
    back <- sf_project(system_text(case$to), system_text(case$from), projected, keep = TRUE)
    lines <- c(lines,
      sprintf("  %%{name: :%s_inverse, from: %s, to: %s,", case$name, elixir_system(case$to),
              elixir_system(case$from)),
      sprintf("    points: [%s],", paste(apply(projected, 1, pair), collapse = ", ")),
      sprintf("    projected: [%s]},", paste(apply(back, 1, pair), collapse = ", ")))
  }
}
lines <- c(lines, "]")
writeLines(lines, "test/fixtures/project.exs")
