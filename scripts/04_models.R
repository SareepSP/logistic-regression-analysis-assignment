# =============================================================================
# 04_models.R  —  RREAAAPP: APPLY   (Brief Part C; Modelling Steps 1, 2, 4)
#
# Purpose : Fit the models in order: simple -> multiple -> interaction
#   Step 1  Univariable (simple) logistic regression, screen at p < 0.25
#   Step 2  Variable selection -> preliminary main-effects model (Model 1)
#   Step 4  Add phys_activity:obesity -> Model 2; LR test Model 2 vs Model 1
#   (Step 3 multicollinearity and Step 5 goodness-of-fit are in 05_assess.R)
# Input   : data/processed/depression_clean.rds
# Output  : outputs/models/*.rds, outputs/tables/apply_*.csv / .html
# =============================================================================

library(tidyverse)
library(here)
library(broom)
library(gtsummary)
library(broom.helpers) # needed by tbl_regression(); loaded so the Posit manifest includes it

dat <- readRDS(here("data", "processed", "depression_clean.rds"))

tab_dir <- here("outputs", "tables")
mod_dir <- here("outputs", "models"); dir.create(mod_dir, recursive = TRUE, showWarnings = FALSE)

# Helper: tidy a glm on the OR scale with profile-likelihood 95% CI
tidy_or <- function(m) {
  tidy(m, exponentiate = TRUE, conf.int = TRUE) |>
    rename(OR = estimate, lower = conf.low, upper = conf.high) |>
    left_join(tidy(m) |> select(term, b = estimate, se_b = std.error), by = "term") |>
    relocate(b, se_b, .after = term)
}

# Helper: likelihood-based pseudo-R2 (McFadden, Cox-Snell, Nagelkerke)
pseudo_r2 <- function(m) {
  n <- nobs(m); ll1 <- as.numeric(logLik(m))
  ll0 <- as.numeric(logLik(update(m, . ~ 1)))
  cs  <- 1 - exp((2 / n) * (ll0 - ll1))
  tibble(mcfadden = 1 - ll1 / ll0, cox_snell = cs,
         nagelkerke = cs / (1 - exp((2 / n) * ll0)))
}

# =============================================================================
# 0. Sample size check (A5): events per variable
# =============================================================================
n_events <- sum(dat$depression == "depressed")
cat("Events:", n_events, "| Non-events:", nrow(dat) - n_events,
    "| EPV (Model 2, 4 parameters):", round(n_events / 4, 1), "\n")

# =============================================================================
# 1. SIMPLE logistic regression (Modelling Step 1: univariable analysis)
# =============================================================================
covariates <- c("years_working", "phys_activity", "obesity")

simple_models <- map(covariates, \(x)
  glm(reformulate(x, "depression"), family = binomial(link = "logit"), data = dat)
) |> set_names(covariates)

simple_results <- imap_dfr(simple_models, \(m, x) {
  tidy_or(m) |>
    filter(term != "(Intercept)") |>
    mutate(model = paste("Simple:", x),
           lr_p  = drop1(m, test = "LRT")[x, "Pr(>Chi)"],
           aic   = AIC(m))
}) |>
  mutate(screen_p_lt_0.25 = lr_p < 0.25)

cat("\n==== Simple logistic regression (crude ORs) ====\n")
print(simple_results, width = Inf)
write_csv(simple_results, file.path(tab_dir, "apply_simple_models.csv"))

# gtsummary version of the crude table
tbl_uv <- dat |>
  select(depression, all_of(covariates)) |>
  tbl_uvregression(method = glm, y = depression,
                   method.args = list(family = binomial),
                   exponentiate = TRUE) |>
  bold_labels()
gt::gtsave(as_gt(tbl_uv), file.path(tab_dir, "apply_simple_models.html"))

# =============================================================================
# 2. MULTIPLE logistic regression (Modelling Step 2: variable selection)
#    All covariates are required by the brief and are clinically relevant,
#    so the "enter" method is used. drop1() LR tests verify each variable's
#    contribution (backward-elimination check).
# =============================================================================
m1 <- glm(depression ~ years_working + phys_activity + obesity,
          family = binomial(link = "logit"), data = dat)

cat("\n==== Model 1: main effects ====\n")
print(summary(m1))
cat("\nLR test for dropping each term from Model 1:\n")
print(drop1(m1, test = "LRT"))

# =============================================================================
# 3. INTERACTION model (Modelling Step 4: 2-way interaction term)
# =============================================================================
m2 <- glm(depression ~ years_working + phys_activity + obesity +
            phys_activity:obesity,
          family = binomial(link = "logit"), data = dat)

cat("\n==== Model 2: with phys_activity x obesity ====\n")
print(summary(m2))

cat("\n==== Likelihood-ratio test: Model 2 vs Model 1 ====\n")
lrt_12 <- anova(m1, m2, test = "LRT")
print(lrt_12)

# =============================================================================
# 4. Collect results
# =============================================================================
coef_table <- bind_rows(
  tidy_or(m1) |> mutate(model = "Model 1"),
  tidy_or(m2) |> mutate(model = "Model 2")
)
write_csv(coef_table, file.path(tab_dir, "apply_model_coefficients.csv"))

fit_stats <- map_dfr(list(`Model 1` = m1, `Model 2` = m2), \(m)
  glance(m) |>
    select(null.deviance, deviance, df.residual, logLik, AIC, BIC) |>
    bind_cols(pseudo_r2(m)) |>
    mutate(converged = m$converged, iterations = m$iter),
  .id = "model") |>
  mutate(lrt_chisq_vs_m1 = c(NA, lrt_12$Deviance[2]),
         lrt_p_vs_m1     = c(NA, lrt_12$`Pr(>Chi)`[2]))
cat("\n==== Fit statistics ====\n")
print(fit_stats, width = Inf)
write_csv(fit_stats, file.path(tab_dir, "apply_fit_statistics.csv"))

# Stratum-specific effects from Model 2 (linear combinations of coefficients)
lincom <- function(m, weights, label) {
  b <- coef(m); V <- vcov(m)
  w <- setNames(rep(0, length(b)), names(b)); w[names(weights)] <- weights
  est <- sum(w * b); se <- sqrt(drop(t(w) %*% V %*% w))
  tibble(effect = label, b = est, se = se,
         OR = exp(est), lower = exp(est - 1.96 * se), upper = exp(est + 1.96 * se),
         p = 2 * pnorm(-abs(est / se)))
}
strata <- bind_rows(
  lincom(m2, c(phys_activity = 1), "PA +1 point, not obese"),
  lincom(m2, c(phys_activity = 1, `phys_activity:obesityobese` = 1), "PA +1 point, obese"),
  map_dfr(c(2, 5, 8), \(pa)
    lincom(m2, c(obesityobese = 1, `phys_activity:obesityobese` = pa),
           paste0("Obese vs not obese at PA = ", pa)))
)
cat("\n==== Model 2: stratum-specific ORs (Wald 95% CI) ====\n")
print(strata, width = Inf)
write_csv(strata, file.path(tab_dir, "apply_model2_stratum_effects.csv"))

# Side-by-side gtsummary table
tbl_m <- tbl_merge(
  list(tbl_regression(m1, exponentiate = TRUE),
       tbl_regression(m2, exponentiate = TRUE)),
  tab_spanner = c("**Model 1**", "**Model 2**"),
  quiet = TRUE
)
gt::gtsave(as_gt(tbl_m), file.path(tab_dir, "apply_models_1_2.html"))

# =============================================================================
# 5. Save model objects for Assess / Present
# =============================================================================
saveRDS(simple_models, file.path(mod_dir, "simple_models.rds"))
saveRDS(m1, file.path(mod_dir, "model1.rds"))
saveRDS(m2, file.path(mod_dir, "model2.rds"))
cat("\nSaved models to outputs/models/\n")
