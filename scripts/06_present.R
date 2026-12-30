# =============================================================================
# 06_present.R  —  RREAAAPP: PRESENT   (Brief Part E; Modelling Step 6)
#
# Purpose : Produce the tables and figures a reader will actually see:
#   1. Final regression table (Models 1 and 2, ORs, CI, p, AIC, pseudo-R2)
#   2. Interaction plot: predicted P(depression) vs PA, by obesity
#   3. Forest plot of the effects within each group
#   4. SENSITIVITY FIT: Model 2 refitted without the influential points
#   5. Recheck of the Assess concerns (years x PA, non-linearity of years)
#      after removing the influential points
#   6. Estimates vs the known simulation truth (possible only with simulated data)
#   7. Labelled influence plot (tidied version of the Assess bubble plot)
# Input   : data/processed/depression_clean.rds, outputs/models/*.rds,
#           outputs/tables/assess_influence_key.csv
# Output  : outputs/tables/present_*.csv / .html, outputs/figures/present_*.png,
#           outputs/models/model2_sensitivity_*.rds
# =============================================================================

library(tidyverse)
library(here)
library(broom)
library(gtsummary)
library(broom.helpers) # needed by tbl_regression(); loaded so the Posit manifest includes it
library(patchwork)
library(ggrepel)

dat <- readRDS(here("data", "processed", "depression_clean.rds"))
m1  <- readRDS(here("outputs", "models", "model1.rds"))
m2  <- readRDS(here("outputs", "models", "model2.rds"))

fig_dir <- here("outputs", "figures"); tab_dir <- here("outputs", "tables")
mod_dir <- here("outputs", "models")
save_fig <- function(p, name, w = 8, h = 5)
  ggsave(file.path(fig_dir, paste0(name, ".png")), p, width = w, height = h, dpi = 300)
theme_set(theme_minimal(base_size = 12))
pal_ob <- c("not obese" = "#55A868", "obese" = "#C44E52")

# ---- helpers ----------------------------------------------------------------
pseudo_r2 <- function(m) {
  n <- nobs(m); ll1 <- as.numeric(logLik(m)); ll0 <- as.numeric(logLik(update(m, . ~ 1)))
  cs <- 1 - exp((2 / n) * (ll0 - ll1))
  c(mcfadden = 1 - ll1 / ll0, nagelkerke = cs / (1 - exp((2 / n) * ll0)))
}
lincom <- function(m, weights, label) {
  b <- coef(m); V <- vcov(m)
  w <- setNames(rep(0, length(b)), names(b)); w[names(weights)] <- weights
  est <- sum(w * b); se <- sqrt(drop(t(w) %*% V %*% w))
  tibble(effect = label, b = est, se = se, OR = exp(est),
         lower = exp(est - 1.96 * se), upper = exp(est + 1.96 * se),
         p = 2 * pnorm(-abs(est / se)))
}
stratum_effects <- function(m) bind_rows(
  lincom(m, c(phys_activity = 1), "PA +1, not obese"),
  lincom(m, c(phys_activity = 1, `phys_activity:obesityobese` = 1), "PA +1, obese"),
  map_dfr(c(2, 5, 8), \(pa) lincom(m, c(obesityobese = 1, `phys_activity:obesityobese` = pa),
                                   paste0("Obese vs not obese, PA = ", pa))),
  lincom(m, c(years_working = 10), "Years working +10")
)

# =============================================================================
# 1. FINAL REGRESSION TABLE
# =============================================================================
fit_rows <- function(m) {
  r2 <- pseudo_r2(m)
  tibble(AIC = AIC(m), BIC = BIC(m), `Residual deviance` = deviance(m),
         `McFadden pseudo-R²` = r2[["mcfadden"]], `Nagelkerke pseudo-R²` = r2[["nagelkerke"]])
}
tbl_final <- tbl_merge(
  list(
    tbl_regression(m1, exponentiate = TRUE,
                   label = list(years_working ~ "Years working (per year)",
                                phys_activity ~ "Physical activity (per point)",
                                obesity ~ "Obesity")) |>
      add_glance_table(glance_fun = \(x) fit_rows(x), include = everything()),
    tbl_regression(m2, exponentiate = TRUE,
                   label = list(years_working ~ "Years working (per year)",
                                phys_activity ~ "Physical activity (per point)",
                                obesity ~ "Obesity",
                                `phys_activity:obesity` ~ "Physical activity × obesity")) |>
      add_glance_table(glance_fun = \(x) fit_rows(x), include = everything())
  ),
  tab_spanner = c("**Model 1: main effects**", "**Model 2: with interaction**"),
  quiet = TRUE
) |>
  # Model 1 has no interaction row, so tbl_merge places its fit statistics
  # before the interaction; move all fit-statistic rows to the bottom
  modify_table_body(\(x) dplyr::arrange(x, row_type == "glance_statistic")) |>
  modify_footnote_header("OR = odds ratio; CI = profile-likelihood 95% confidence interval",
                         columns = all_stat_cols(), replace = FALSE)
gt::gtsave(as_gt(tbl_final), file.path(tab_dir, "present_table_final_models.html"))

# =============================================================================
# 2. INTERACTION PLOT (years_working fixed at its mean)
# =============================================================================
yw_mean <- mean(dat$years_working)
grid <- expand_grid(phys_activity = seq(0, 10, by = 0.1),
                    obesity = factor(c("not obese", "obese"), levels = levels(dat$obesity)),
                    years_working = yw_mean)

predict_ci <- function(m, newdata, label) {
  pr <- predict(m, newdata, type = "link", se.fit = TRUE)
  newdata |> mutate(model = label, fit = plogis(pr$fit),
                    lower = plogis(pr$fit - 1.96 * pr$se.fit),
                    upper = plogis(pr$fit + 1.96 * pr$se.fit))
}
pred_m2 <- predict_ci(m2, grid, "Model 2 (interaction)")
pred_m1 <- predict_ci(m1, grid, "Model 1 (no interaction)")

# Rug of observed PA values; observed % depressed in PA bands as points
obs_pts <- dat |>
  mutate(pa_band = cut(phys_activity, breaks = seq(0, 10, 2), include.lowest = TRUE)) |>
  group_by(obesity, pa_band) |>
  summarise(phys_activity = mean(phys_activity), p_obs = mean(depression == "depressed"),
            n = n(), .groups = "drop")

p_inter <- ggplot(pred_m2, aes(phys_activity, fit, colour = obesity, fill = obesity)) +
  geom_ribbon(aes(ymin = lower, ymax = upper), alpha = .15, colour = NA) +
  geom_line(linewidth = 1.1) +
  geom_point(data = obs_pts, aes(y = p_obs, size = n), shape = 21, colour = "black", alpha = .8) +
  geom_rug(data = dat, aes(x = phys_activity, colour = obesity), inherit.aes = FALSE,
           sides = "b", alpha = .4) +
  scale_colour_manual(values = pal_ob) + scale_fill_manual(values = pal_ob) +
  scale_y_continuous(labels = scales::percent, limits = c(0, 0.8)) +
  scale_x_continuous(breaks = 0:10) +
  labs(x = "Physical activity score", y = "Predicted probability of depression",
       colour = NULL, fill = NULL, size = "n (observed)",
       title = "Predicted probability of depression by physical activity and obesity",
       subtitle = sprintf("Model 2, years working fixed at the mean (%.1f years); bands = 95%% CI; points = observed proportions", yw_mean))
save_fig(p_inter, "present_interaction_plot", w = 9, h = 5.5)

# Model 1 vs Model 2 side by side (shows what the interaction adds)
p_m1m2 <- bind_rows(pred_m1, pred_m2) |>
  ggplot(aes(phys_activity, fit, colour = obesity, fill = obesity)) +
  geom_ribbon(aes(ymin = lower, ymax = upper), alpha = .15, colour = NA) +
  geom_line(linewidth = 1) +
  facet_wrap(~ model) +
  scale_colour_manual(values = pal_ob) + scale_fill_manual(values = pal_ob) +
  scale_y_continuous(labels = scales::percent) +
  labs(x = "Physical activity score", y = "Predicted probability of depression",
       colour = NULL, fill = NULL)
save_fig(p_m1m2, "present_model1_vs_model2", w = 10, h = 4.5)

# =============================================================================
# 3. SENSITIVITY FIT
# =============================================================================
key <- read_csv(file.path(tab_dir, "assess_influence_key.csv"), show_col_types = FALSE)
top5_ids <- key |> slice_max(.cooksd, n = 5) |> pull(id)       # 42, 57, 179, 189, 100
key_ids  <- key$id                                             # all 13 key points

m2_s1 <- update(m2, data = filter(dat, !id %in% top5_ids))
m2_s2 <- update(m2, data = filter(dat, !id %in% key_ids))
saveRDS(m2_s1, file.path(mod_dir, "model2_sensitivity_top5.rds"))
saveRDS(m2_s2, file.path(mod_dir, "model2_sensitivity_key13.rds"))

fits <- list(`Full data (n = 400)` = m2,
             `Without top 5 (n = 395)` = m2_s1,
             `Without 13 key points (n = 387)` = m2_s2)

sens_coef <- imap_dfr(fits, \(m, nm) tidy(m, exponentiate = TRUE, conf.int = TRUE) |>
                        mutate(fit = nm)) |>
  select(fit, term, OR = estimate, lower = conf.low, upper = conf.high, p = p.value)
sens_strata <- imap_dfr(fits, \(m, nm) stratum_effects(m) |> mutate(fit = nm))
sens_fit <- imap_dfr(fits, \(m, nm) {
  m1_x <- update(m, . ~ . - phys_activity:obesity)
  tibble(fit = nm, n = nobs(m), events = sum(m$y), AIC = AIC(m),
         interaction_LR_p = anova(m1_x, m, test = "LRT")$`Pr(>Chi)`[2],
         nagelkerke = pseudo_r2(m)[["nagelkerke"]])
})

# Percent change in each coefficient vs the full-data fit
pct_change <- imap_dfr(fits[-1], \(m, nm)
  tibble(fit = nm, term = names(coef(m2)),
         b_full = coef(m2), b_sens = coef(m)[names(coef(m2))],
         pct_change = 100 * (b_sens - b_full) / abs(b_full)))

cat("\n==== Sensitivity: coefficients (OR) ====\n"); print(sens_coef, n = Inf)
cat("\n==== Sensitivity: effects within each group ====\n"); print(sens_strata, n = Inf, width = Inf)
cat("\n==== Sensitivity: fit ====\n"); print(sens_fit)
cat("\n==== Sensitivity: % change in b ====\n"); print(pct_change, n = Inf)

write_csv(sens_coef,   file.path(tab_dir, "present_sensitivity_coefficients.csv"))
write_csv(sens_strata, file.path(tab_dir, "present_sensitivity_strata.csv"))
write_csv(sens_fit,    file.path(tab_dir, "present_sensitivity_fit.csv"))
write_csv(pct_change,  file.path(tab_dir, "present_sensitivity_pct_change.csv"))

# Sensitivity table for the reader (gtsummary)
tbl_sens <- tbl_merge(
  map(fits, \(m) tbl_regression(m, exponentiate = TRUE)),
  tab_spanner = paste0("**", names(fits), "**")
)
gt::gtsave(as_gt(tbl_sens), file.path(tab_dir, "present_table_sensitivity.html"))

# Forest plot: effects within each group, full vs sensitivity
p_forest <- sens_strata |>
  mutate(effect = fct_rev(fct_inorder(effect)), fit = fct_inorder(fit)) |>
  ggplot(aes(OR, effect, colour = fit)) +
  geom_vline(xintercept = 1, linetype = 2) +
  geom_pointrange(aes(xmin = lower, xmax = upper), position = position_dodge(width = .6)) +
  scale_x_log10(breaks = c(.5, .75, 1, 1.5, 2, 4, 8, 16)) +
  scale_colour_manual(values = c("black", "#4C72B0", "#DD8452")) +
  labs(x = "Odds ratio (log scale, 95% CI)", y = NULL, colour = NULL) +
  theme(legend.position = "bottom")
save_fig(p_forest, "present_forest_sensitivity", w = 9, h = 5)

# Interaction plot: full vs sensitivity predictions
pred_sens <- imap_dfr(fits, \(m, nm) predict_ci(m, grid, nm))
p_inter_sens <- ggplot(pred_sens, aes(phys_activity, fit, colour = obesity,
                                      linetype = fct_inorder(model))) +
  geom_line(linewidth = .9) +
  scale_colour_manual(values = pal_ob) +
  scale_y_continuous(labels = scales::percent) +
  labs(x = "Physical activity score", y = "Predicted probability of depression",
       colour = NULL, linetype = NULL) +
  theme(legend.position = "bottom", legend.box = "vertical")
save_fig(p_inter_sens, "present_interaction_sensitivity", w = 8, h = 5.5)

# =============================================================================
# 4. RECHECK OF THE ASSESS CONCERNS AFTER REMOVING THE INFLUENTIAL POINTS
# =============================================================================
recheck <- imap_dfr(fits, \(m, nm) {
  base <- m   # m$data already holds the rows used in this fit
  m_ywpa <- update(base, . ~ . + years_working:phys_activity)
  m_bt   <- update(base, . ~ . + I(years_working * log(years_working)))
  ywpa <- summary(m_ywpa)$coefficients["years_working:phys_activity", ]
  bt   <- summary(m_bt)$coefficients["I(years_working * log(years_working))", ]
  tibble(fit = nm,
         years_x_pa_b = ywpa[["Estimate"]], years_x_pa_se = ywpa[["Std. Error"]],
         years_x_pa_p = anova(base, m_ywpa, test = "LRT")$`Pr(>Chi)`[2],
         box_tidwell_years_b = bt[["Estimate"]], box_tidwell_years_se = bt[["Std. Error"]],
         box_tidwell_years_p = anova(base, m_bt, test = "LRT")$`Pr(>Chi)`[2],
         hl_p = ResourceSelection::hoslem.test(base$y, fitted(base), g = 10)$p.value)
})
cat("\n==== Recheck of Assess concerns ====\n"); print(recheck)
write_csv(recheck, file.path(tab_dir, "present_recheck_assess_concerns.csv"))

# =============================================================================
# 5. ESTIMATES vs SIMULATION TRUTH (only possible because the data are simulated)
# =============================================================================
truth <- c(`(Intercept)` = 0.20, years_working = 0.04, phys_activity = -0.40,
           obesityobese = -0.80, `phys_activity:obesityobese` = 0.37)
vs_truth <- imap_dfr(fits, \(m, nm) {
  ci <- confint.default(m)
  tibble(fit = nm, term = names(coef(m)), true_b = truth[names(coef(m))],
         est_b = coef(m), lower = ci[, 1], upper = ci[, 2]) |>
    mutate(truth_in_ci = true_b >= lower & true_b <= upper)
})
cat("\n==== Estimates vs true coefficients ====\n"); print(vs_truth, n = Inf)
write_csv(vs_truth, file.path(tab_dir, "present_estimates_vs_truth.csv"))

p_truth <- vs_truth |>
  filter(term != "(Intercept)") |>
  mutate(fit = fct_inorder(fit)) |>
  ggplot(aes(est_b, term, colour = fit)) +
  geom_vline(xintercept = 0, colour = "grey70") +
  geom_pointrange(aes(xmin = lower, xmax = upper), position = position_dodge(width = .6)) +
  geom_point(aes(x = true_b), shape = 4, size = 4, colour = "red", stroke = 1.3,
             data = \(d) distinct(d, term, true_b)) +
  scale_colour_manual(values = c("black", "#4C72B0", "#DD8452")) +
  labs(x = "Coefficient b (logit scale, Wald 95% CI); red × = true value", y = NULL, colour = NULL) +
  theme(legend.position = "bottom")
save_fig(p_truth, "present_estimates_vs_truth", w = 9, h = 5)

# =============================================================================
# 6. LABELLED INFLUENCE PLOT (tidy version for the report)
# =============================================================================
infl <- read_csv(file.path(tab_dir, "assess_influence_all.csv"), show_col_types = FALSE)
p_infl <- ggplot(infl, aes(.hat, .std.resid, size = .cooksd, colour = obesity)) +
  geom_point(alpha = .5) +
  geom_vline(xintercept = 2 * 5 / 400, linetype = 2) +
  geom_hline(yintercept = c(-2, 2), linetype = 2) +
  geom_text_repel(data = filter(infl, id %in% top5_ids), aes(label = id),
                  size = 3.5, colour = "black", min.segment.length = 0, seed = 1) +
  scale_colour_manual(values = pal_ob) +
  labs(x = "Leverage (hat value)", y = "Standardised deviance residual",
       size = "Cook's D", colour = NULL,
       subtitle = "Dashed lines: leverage 2k/n = 0.025, |residual| = 2. Labelled: top 5 by Cook's D")
save_fig(p_infl, "present_influence_plot", w = 9, h = 5.5)

cat("\nPresent complete.\n")
