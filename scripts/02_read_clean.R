# =============================================================================
# 02_read_clean.R  —  RREAAAPP: READ
#
# Purpose : Import the raw CSV, make column names clean, check structure,
#           and attach labels / reference levels (coding from docs/01_reason.md)
# Input   : data/raw/depression_data.csv
# Output  : data/processed/depression_clean.rds   (labelled factors kept)
#           outputs/tables/read_structure_check.csv
# Note    : Nothing is removed or changed here; data values stay as received.
# =============================================================================

library(tidyverse)
library(here)
library(janitor)

# -----------------------------------------------------------------------------
# 1. Import (explicit column types so nothing is guessed)
# -----------------------------------------------------------------------------
raw <- read_csv(
  here("data", "raw", "depression_data.csv"),
  col_types = cols(.default = col_double(), id = col_integer())
)

# -----------------------------------------------------------------------------
# 2. Clean column names (snake_case, no spaces / capitals / symbols)
# -----------------------------------------------------------------------------
dat <- raw |> clean_names()
cat("Column names before:", names(raw), "\n")
cat("Column names after :", names(dat), "\n")

# -----------------------------------------------------------------------------
# 3. Structure check: types, missing values, duplicates, unexpected codes
# -----------------------------------------------------------------------------
glimpse(dat)

structure_check <- tibble(
  variable  = names(dat),
  class     = map_chr(dat, \(x) class(x)[1]),
  n_missing = map_int(dat, \(x) sum(is.na(x))),
  n_unique  = map_int(dat, n_distinct),
  min       = map_dbl(dat, min, na.rm = TRUE),
  max       = map_dbl(dat, max, na.rm = TRUE)
)
print(structure_check)

cat("Duplicate ids        :", sum(duplicated(dat$id)), "\n")
cat("Fully duplicated rows:", sum(duplicated(select(dat, -id))), "\n")
cat("depression codes     :", sort(unique(dat$depression)), "\n")
cat("obesity codes        :", sort(unique(dat$obesity)), "\n")

# -----------------------------------------------------------------------------
# 4. Labels and reference levels
#    - depression: 0 = not depressed (ref), 1 = depressed (event modelled)
#    - obesity   : 0 = not obese (ref),     1 = obese
#    glm() models P(second level), so "depressed" is the event.
# -----------------------------------------------------------------------------
dat <- dat |>
  mutate(
    depression = factor(depression, levels = c(0, 1),
                        labels = c("not depressed", "depressed")),
    obesity    = factor(obesity, levels = c(0, 1),
                        labels = c("not obese", "obese"))
  )

# Variable labels (picked up by gtsummary tables later)
attr(dat$depression,    "label") <- "Depression"
attr(dat$years_working, "label") <- "Years working"
attr(dat$phys_activity, "label") <- "Physical activity score (0-10)"
attr(dat$obesity,       "label") <- "Obesity"

stopifnot(levels(dat$depression)[1] == "not depressed",
          levels(dat$obesity)[1]    == "not obese",
          !anyNA(dat))

# -----------------------------------------------------------------------------
# 5. Save
# -----------------------------------------------------------------------------
dir.create(here("data", "processed"), recursive = TRUE, showWarnings = FALSE)
dir.create(here("outputs", "tables"), recursive = TRUE, showWarnings = FALSE)

saveRDS(dat, here("data", "processed", "depression_clean.rds"))
write_csv(structure_check, here("outputs", "tables", "read_structure_check.csv"))

cat("\nSaved data/processed/depression_clean.rds (", nrow(dat), "rows )\n")
