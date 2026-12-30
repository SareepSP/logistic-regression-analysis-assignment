# =============================================================================
# 01_generate_data.R
# Simulate the logistic regression dataset (Assignment Part A, Dataset 2)
#
# Outcome   : depression (0 = not depressed, 1 = depressed; outcome of interest = 1)
# Covariates: years_working (0-40), phys_activity (0-10),
#             obesity (0 = not obese [reference], 1 = obese)
# Feature   : phys_activity x obesity interaction on the logit scale
#
# Output    : data/raw/depression_data.csv
# Run from  : the project root (here::here() finds PracticalMLogRegression.Rproj)
#
# This script only GENERATES and CHECKS the data. No analysis is done here.
# =============================================================================

library(tidyverse)
library(here)

set.seed(2026)
n <- 400

# -----------------------------------------------------------------------------
# 1. True coefficients (logit scale) - justified in README.md
# -----------------------------------------------------------------------------
b0       <-  0.20   # intercept: tuned so that ~30% are depressed
b_years  <-  0.04   # per year worked           -> OR 1.04 (1.49 per 10 years)
b_pa     <- -0.40   # per PA point, NOT obese   -> OR 0.67 (assumed inverse association)
b_obese  <- -0.80   # obese vs not obese at PA = 0 (extrapolation, see README)
b_int    <-  0.37   # PA x obese                -> PA slope in obese = -0.03

# -----------------------------------------------------------------------------
# 2. Covariates
# -----------------------------------------------------------------------------
sim <- tibble(id = 1:n) |>
  mutate(
    # obesity: Bernoulli with p = 0.30
    obesity = rbinom(n, size = 1, prob = 0.30),

    # years_working: scaled Beta(2, 3.2) -> right-skewed, mean ~15 years,
    # bounded in [0, 40] by construction
    years_working = round(40 * rbeta(n, shape1 = 2, shape2 = 3.2), 1),

    # phys_activity: mean depends mildly on obesity (-1.2 points) and on
    # years_working (-0.03 per year), giving realistic but weak correlations.
    # Generated on the logit scale and mapped back to (0, 10), so it can
    # never fall outside the 0-10 range.
    pa_mean       = 5.5 - 1.2 * obesity - 0.03 * (years_working - 15),
    phys_activity = round(10 * plogis(qlogis(pa_mean / 10) + rnorm(n, 0, 1)), 1)
  )

# -----------------------------------------------------------------------------
# 3. Outcome from the true logistic model (with interaction)
# -----------------------------------------------------------------------------
sim <- sim |>
  mutate(
    eta        = b0 + b_years * years_working + b_pa * phys_activity +
                 b_obese * obesity + b_int * phys_activity * obesity,
    p_true     = plogis(eta),                      # true P(depressed)
    depression = rbinom(n, size = 1, prob = p_true)
  )

# -----------------------------------------------------------------------------
# 4. Plant 4 unusual-but-in-range observations (for Explore / Assess steps)
#    They overwrite 4 randomly chosen rows so they are not obvious by position.
#    Each one goes against the true model -> large residual and/or leverage.
# -----------------------------------------------------------------------------
planted_ids <- sort(sample(sim$id, 4))

planted <- tibble(
  id            = planted_ids,
  # A: not obese, very active, new worker, depressed     (true p very low)
  # B: not obese, very active, new worker, depressed     (true p very low)
  # C: obese, almost inactive, near retirement, NOT depressed (true p high)
  # D: obese, maximal activity, brand-new worker, depressed (extreme PA in
  #    the small obese group -> high leverage on the interaction term)
  years_working = c( 1.5,  0.8, 39.2,  0.3),
  phys_activity = c( 9.8,  9.6,  0.4,  9.9),
  obesity       = c(   0,    0,    1,    1),
  depression    = c(   1,    1,    0,    1)
)

sim <- sim |>
  rows_update(planted, by = "id") |>
  # recompute the true probability for the planted rows (for the record only)
  mutate(p_true = plogis(b0 + b_years * years_working + b_pa * phys_activity +
                         b_obese * obesity + b_int * phys_activity * obesity))

# -----------------------------------------------------------------------------
# 5. Keep only the variables an analyst would receive, and save
#    (0/1 codes are kept; labels are applied in the Read step)
# -----------------------------------------------------------------------------
depression_data <- sim |>
  select(id, depression, years_working, phys_activity, obesity)

dir.create(here("data", "raw"), recursive = TRUE, showWarnings = FALSE)
write_csv(depression_data, here("data", "raw", "depression_data.csv"))

# -----------------------------------------------------------------------------
# 6. Checks before finishing (description only - no analysis)
# -----------------------------------------------------------------------------
cat("\n==== Dimensions ====\n")
print(dim(depression_data))

cat("\n==== Ranges of continuous variables ====\n")
depression_data |>
  summarise(across(c(years_working, phys_activity),
                   list(min = min, max = max))) |>
  print()

cat("\n==== % obese and % depressed ====\n")
depression_data |>
  summarise(pct_obese     = round(100 * mean(obesity), 1),
            pct_depressed = round(100 * mean(depression), 1)) |>
  print()

cat("\n==== Out-of-range values (should all be 0) ====\n")
depression_data |>
  summarise(
    years_out_of_0_40 = sum(years_working < 0 | years_working > 40),
    pa_out_of_0_10    = sum(phys_activity < 0 | phys_activity > 10),
    missing_values    = sum(is.na(pick(everything())))
  ) |>
  print()

stopifnot(
  all(between(depression_data$years_working, 0, 40)),
  all(between(depression_data$phys_activity, 0, 10)),
  all(depression_data$obesity %in% 0:1),
  all(depression_data$depression %in% 0:1)
)

cat("\nPlanted rows (ids):", planted_ids, "\n")
cat("Saved:", here("data", "raw", "depression_data.csv"), "\n")
