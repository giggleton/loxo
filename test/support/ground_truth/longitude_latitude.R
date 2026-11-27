# Writes test/fixtures/longitude_latitude.exs, whether each coordinate system is longitude and
# latitude, from PROJ itself through R's sf. Run it from the repository root, in Giggly's R image
# with sf:
#
#   docker run --rm --user "$(id -u):$(id -g)" -v "$PWD":/work -w /work \
#     giggly-r:ggplot2-4.0.3-sf Rscript test/support/ground_truth/longitude_latitude.R
#
# Each system as loxodrome is given it, and sf's st_is_longlat() of it.

suppressMessages(library(sf))

systems <- list(
  4326, 4269, 4258, 3857, 5070, 27700, 2154, 32633,
  "+proj=longlat +datum=WGS84 +no_defs", "+proj=latlong +ellps=GRS80",
  "+proj=ortho +lon_0=-100 +lat_0=40", "+proj=robin", "+proj=merc +datum=WGS84"
)

elixir_system <- function(system) {
  if (is.numeric(system)) grouped(as.character(system)) else paste0('"', system, '"')
}

# A whole number as Elixir writes it, grouped in threes by underscores past four digits, as credo
# asks of a literal.
grouped <- function(digits) {
  if (nchar(digits) <= 4) return(digits)
  groups <- character(0)
  while (nchar(digits) > 3) {
    groups <- c(substr(digits, nchar(digits) - 2, nchar(digits)), groups)
    digits <- substr(digits, 1, nchar(digits) - 3)
  }
  paste(c(digits, groups), collapse = "_")
}

lines <- c(
  "# Written by test/support/ground_truth/longitude_latitude.R from PROJ 9.8.1 through R's sf;",
  "# never by hand.",
  "["
)
for (system in systems) {
  lines <- c(lines, sprintf("  {%s, %s},", elixir_system(system),
                            tolower(as.character(isTRUE(st_is_longlat(st_crs(system)))))))
}
lines[length(lines)] <- sub(",$", "", lines[length(lines)])
lines <- c(lines, "]")
writeLines(lines, "test/fixtures/longitude_latitude.exs")
