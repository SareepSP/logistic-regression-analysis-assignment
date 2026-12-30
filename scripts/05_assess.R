# =============================================================================
# 05_assess.R  —  RREAAAPP: ASSESS   (Brief Part D; Modelling Steps 3 and 5)
#
# Purpose : Check the fitted models against their assumptions (docs/02_assume.md),
#           look for what the model left out, and list outliers and
#           influential points. Nothing is removed here (the sensitivity fit
#           comes in the Present step).
#   A3 Linearity in the logit      - Box-Tidwell, empirical logits, GAM
#   A4 Multicollinearity (Step 3)  - VIF, correlation of estimates
#   A6 What the model left out     - added-term LR tests, binned residuals
#   Step 5 Goodness of fit         - Hosmer-Lemeshow, classification, ROC, calibration
#   A7 Outliers / influence        - std. residuals, leverage, Cook's D, DFBETAS
# Input   : data/processed/depression_clean.rds, outputs/models/model{1,2}.rds
# Output  : outputs/tables/assess_*.csv, outputs/figures/assess_*.png
# =============================================================================

library(tidyverse)
library(here)
library(broom)
library(car)               # vif()
library(ResourceSelection) # hoslem.test()
library(pROC)              # roc(), auc()
library(mgcv)              # gam() smooth check of linearity
library(patchwork)
library(ggrepel)           # non-overlapping id labels

dat <- readRDS(here("data", "processed", "depression_clean.rds"))
m1  <- readRDS(here("outputs", "models", "model1.rds"))
m2  <- readRDS(here("outputs", "models", "model2.rds"))

fig_dir <- here("outputs", "figures"); tab_dir <- here("outputs", "tables")
save_fig <- function(p, name, w = 8, h = 5)
  ggsave(file.path(fig_dir, paste0(name, ".png")), p, width = w, height = h, dpi = 300)
theme_set(theme_minimal(base_size = 12))
pal_ob <- c("not obese" = "#55A868", "obese" = "#C44E52")

y <- as.integer(dat$depression == "depressed")

# Model carried forward = preliminary final model from Apply.
# Interaction LR test p = 0.015 < 0.05  -> Model 2 (decision rule in docs/01_reason.md)
lrt_p <- anova(m1, m2, test = "LRT")$`Pr(>Chi)`[2]
final <- if (lrt_p < 0.05) m2 else m1
final_name <- if (lrt_p < 0.05) "Model 2" else "Model 1"
cat("Preliminary final model:", final_name, "(interaction LR p =", signif(lrt_p, 3), ")\n")

# =============================================================================
# A4 / Step 3. MULTICOLLINEARITY
# =============================================================================
cat("\n==== VIF, Model 1 ====\n"); vif_m1 <- vif(m1); print(vif_m1)
cat("\n==== VIF, Model 2 (interaction inflates VIF by construction) ====\n")
vif_m2 <- suppressMessages(vif(m2, type = "terms")); print(vif_m2)

# Model 2 with PA centred at its mean: removes the structural collinearity
# between PA and PA x obesity. Same fit, more readable VIFs.
dat_c <- dat |> mutate(pa_c = phys_activity - mean(phys_activity))
m2_c  <- glm(depression ~ years_working + pa_c * obesity, binomial, data = dat_c)
cat("\n==== GVIF, Model 2 with centred PA (term-wise) ====\n")
vif_m2c <- vif(m2_c, type = "terms"); print(vif_m2c)
cat("Same deviance as Model 2? ", all.equal(deviance(m2_c), deviance(m2)), "\n")

vif_tab <- bind_rows(
  tibble(model = "Model 1", term = names(vif_m1), vif = unname(vif_m1)),
  tibble(model = "Model 2 (PA centred)", term = names(vif_m2c), vif = unname(vif_m2c))
)
write_csv(vif_tab, file.path(tab_dir, "assess_vif.csv"))

cat("\n==== Correlation of estimates, Model 1 ====\n")
print(round(cov2cor(vcov(m1)), 2))
cat("\n==== Correlation of estimates, Model 2 ====\n")
print(round(cov2cor(vcov(m2)), 2))

# =============================================================================
# A3. LINEARITY IN THE LOGIT
# =============================================================================
# (a) Box-Tidwell: add x*ln(x) for each continuous covariate (all values > 0)
stopifnot(min(dat$years_working) > 0, min(dat$phys_activity) > 0)
bt <- update(final, . ~ . + I(years_working * log(years_working)) +
                            I(phys_activity * log(phys_activity)))
bt_tab <- tidy(bt) |> filter(str_detect(term, "log")) |>
  mutate(lr_p_joint = anova(final, bt, test = "LRT")$`Pr(>Chi)`[2])
cat("\n==== Box-Tidwell terms (p < 0.05 suggests non-linearity) ====\n")
print(bt_tab, width = Inf)
write_csv(bt_tab, file.path(tab_dir, "assess_box_tidwell.csv"))

# (b) GAM: replace linear terms by smooths (PA smooth separately by obesity)
gam_fit <- gam(depression ~ s(years_working) + obesity + s(phys_activity, by = obesity),
               family = binomial, data = dat, method = "REML")
gam_tab <- as_tibble(summary(gam_fit)$s.table, rownames = "smooth") |>
  rename(edf = edf, p_value = `p-value`)
cat("\n==== GAM smooth terms (edf ~ 1 means linear) ====\n"); print(gam_tab)
write_csv(gam_tab, file.path(tab_dir, "assess_gam_smooths.csv"))

# (c) Empirical logit plots by deciles, with the fitted linear logit overlaid
emp_logit <- function(x, group = NULL, nbin = 10) {
  tibble(x = x, y = y, g = group %||% "all") |>
    group_by(g) |>
    mutate(bin = ntile(x, nbin)) |>
    group_by(g, bin) |>
    summarise(x = mean(x), n = n(), e = sum(y), .groups = "drop") |>
    mutate(elogit = log((e + 0.5) / (n - e + 0.5)))   # 0.5 correction for empty cells
}
p_lin <- (
  ggplot(emp_logit(dat$years_working), aes(x, elogit)) +
    geom_point(aes(size = n)) + geom_smooth(method = "lm", formula = y ~ x, se = FALSE) +
    geom_smooth(method = "loess", formula = y ~ x, se = FALSE, linetype = 2, colour = "grey40") +
    labs(x = "Years working (decile means)", y = "Empirical logit", size = "n")
) + (
  ggplot(emp_logit(dat$phys_activity, dat$obesity, nbin = 5), aes(x, elogit, colour = g)) +
    geom_point(aes(size = n)) + geom_smooth(method = "lm", formula = y ~ x, se = FALSE) +
    scale_colour_manual(values = pal_ob) +
    labs(x = "Physical activity (quintile means, by obesity)", y = "Empirical logit",
         colour = NULL, size = "n")
)
save_fig(p_lin, "assess_linearity_empirical_logit", w = 11, h = 4.5)

png(file.path(fig_dir, "assess_linearity_gam.png"), width = 3000, height = 1000, res = 300)
par(mfrow = c(1, 3)); plot(gam_fit, shade = TRUE, scale = 0); dev.off()

# =============================================================================
# A6. WHAT THE MODEL LEFT OUT
# =============================================================================
# (a) Add candidate terms one at a time to the preliminary final model
candidates <- c("I(years_working^2)", "I(phys_activity^2)",
                "years_working:obesity", "years_working:phys_activity",
                "years_working:phys_activity:obesity")
added <- map_dfr(candidates, \(term) {
  m_add <- update(final, as.formula(paste(". ~ . +", term)))
  a <- anova(final, m_add, test = "LRT")
  tibble(added_term = term, lr_chisq = a$Deviance[2], df = a$Df[2],
         p = a$`Pr(>Chi)`[2], aic_change = AIC(m_add) - AIC(final))
})
cat("\n==== Added-term LR tests (vs", final_name, ") ====\n"); print(added)
write_csv(added, file.path(tab_dir, "assess_added_terms.csv"))

# (b) Binned residual plots (mean residual in bins of a covariate / fitted p)
aug <- augment(final, type.predict = "response", type.residuals = "deviance") |>
  mutate(id = dat$id, y = y, pearson = residuals(final, type = "pearson"),
         raw = y - .fitted)
binned <- function(x, label, nbin = 20) {
  tibble(x = x, r = aug$raw, p = aug$.fitted) |>
    mutate(bin = ntile(x, nbin)) |>
    group_by(bin) |>
    summarise(x = mean(x), r = mean(r), n = n(),
              se2 = 2 * sqrt(sum(p * (1 - p))) / n, .groups = "drop") |>
    ggplot(aes(x, r)) +
    geom_ribbon(aes(ymin = -se2, ymax = se2), fill = "grey85") +
    geom_hline(yintercept = 0, linetype = 2) + geom_point() +
    labs(x = label, y = "Mean residual")
}
p_binned <- binned(aug$.fitted, "Fitted probability") +
            binned(dat$years_working, "Years working") +
            binned(dat$phys_activity, "Physical activity")
save_fig(p_binned, "assess_binned_residuals", w = 12, h = 4)

# =============================================================================
# Step 5. GOODNESS OF FIT
# =============================================================================
gof <- map_dfr(list(`Model 1` = m1, `Model 2` = m2), \(m) {
  p  <- fitted(m)
  hl <- hoslem.test(y, p, g = 10)
  r  <- roc(y, p, quiet = TRUE); ci <- ci.auc(r)
  pred <- as.integer(p >= 0.5)
  tibble(hl_chisq = unname(hl$statistic), hl_df = unname(hl$parameter), hl_p = hl$p.value,
         pearson_chisq = sum(residuals(m, "pearson")^2),
         auc = as.numeric(auc(r)), auc_lower = ci[1], auc_upper = ci[3],
         accuracy_0.5 = mean(pred == y),
         sensitivity_0.5 = mean(pred[y == 1] == 1),
         specificity_0.5 = mean(pred[y == 0] == 0))
}, .id = "model")
cat("\n==== Goodness of fit ====\n"); print(gof, width = Inf)
write_csv(gof, file.path(tab_dir, "assess_goodness_of_fit.csv"))

# Hosmer-Lemeshow observed vs expected table (final model)
hl_final <- hoslem.test(y, fitted(final), g = 10)
hl_tab <- as_tibble(cbind(hl_final$observed, hl_final$expected), rownames = "group")
write_csv(hl_tab, file.path(tab_dir, "assess_hosmer_lemeshow_table.csv"))

# Classification table at 0.5 (final model)
class_tab <- table(observed = dat$depression,
                   predicted = if_else(fitted(final) >= 0.5, "depressed", "not depressed"))
cat("\n==== Classification table (cut-off 0.5),", final_name, "====\n"); print(class_tab)
write_csv(as_tibble(class_tab), file.path(tab_dir, "assess_classification_table.csv"))

# ROC curves, both models
roc_df <- map_dfr(list(`Model 1` = m1, `Model 2` = m2), \(m) {
  r <- roc(y, fitted(m), quiet = TRUE)
  tibble(fpr = 1 - r$specificities, tpr = r$sensitivities)
}, .id = "model") |> arrange(model, fpr, tpr)
p_roc <- ggplot(roc_df, aes(fpr, tpr, colour = model)) +
  geom_abline(linetype = 2, colour = "grey60") + geom_step() +
  labs(x = "1 - specificity", y = "Sensitivity", colour = NULL,
       subtitle = paste0("AUC: Model 1 = ", round(gof$auc[1], 3),
                         ", Model 2 = ", round(gof$auc[2], 3))) +
  coord_equal()
save_fig(p_roc, "assess_roc", w = 6, h = 5.5)

# Calibration plot (deciles of predicted risk)
calib <- aug |> mutate(dec = ntile(.fitted, 10)) |>
  group_by(dec) |> summarise(pred = mean(.fitted), obs = mean(y), n = n(), .groups = "drop") |>
  mutate(se = sqrt(obs * (1 - obs) / n))
p_cal <- ggplot(calib, aes(pred, obs)) +
  geom_abline(linetype = 2, colour = "grey60") +
  geom_pointrange(aes(ymin = pmax(obs - 1.96 * se, 0), ymax = pmin(obs + 1.96 * se, 1))) +
  coord_equal(xlim = c(0, 0.8), ylim = c(0, 0.8)) +
  labs(x = "Mean predicted probability", y = "Observed proportion",
       subtitle = paste(final_name, "- deciles of predicted risk"))
save_fig(p_cal, "assess_calibration", w = 5.5, h = 5.5)

# =============================================================================
# A7. OUTLIERS AND INFLUENTIAL POINTS (preliminary final model)
# =============================================================================
n <- nobs(final); k <- length(coef(final))
cut <- list(std_resid = 2, hat = 2 * k / n, cooks = 4 / n, dfbetas = 2 / sqrt(n))
cat("\nCut-offs: |std. resid| > 2, hat >", round(cut$hat, 4),
    ", Cook's D >", round(cut$cooks, 4), ", |DFBETAS| >", round(cut$dfbetas, 3), "\n")

dfb <- as_tibble(dfbetas(final)) |>
  rename_with(\(x) paste0("dfb_", make.names(x)))

infl <- aug |>
  select(id, .fitted, .std.resid, .hat, .cooksd, pearson) |>
  bind_cols(dat |> select(depression, years_working, phys_activity, obesity), dfb) |>
  mutate(
    max_abs_dfbeta   = apply(abs(as.matrix(dfb)), 1, max),
    flag_resid       = abs(.std.resid) > cut$std_resid,
    flag_leverage    = .hat > cut$hat,
    flag_cooks       = .cooksd > cut$cooks,
    flag_dfbetas     = max_abs_dfbeta > cut$dfbetas,
    n_flags          = flag_resid + flag_leverage + flag_cooks + flag_dfbetas
  )

# Which coefficient each flagged point moves most
infl <- infl |>
  rowwise() |>
  mutate(dfbeta_most_affected =
           names(dfb)[which.max(abs(c_across(all_of(names(dfb)))))]) |>
  ungroup()

flagged <- infl |>
  filter(n_flags > 0) |>
  arrange(desc(.cooksd)) |>
  mutate(across(where(is.double), \(x) round(x, 4)))

explore_flags <- read_csv(file.path(tab_dir, "explore_flags.csv"), show_col_types = FALSE)
flagged <- flagged |> mutate(flagged_in_explore = id %in% explore_flags$id)

cat("\n==== Counts of flagged observations ====\n")
print(infl |> summarise(across(starts_with("flag_"), sum), any = sum(n_flags > 0)))
cat("|DFBETAS| > 1 (conventional 'serious' cut-off):",
    sum(infl$max_abs_dfbeta > 1), "observations\n")

# 2/sqrt(n) for DFBETAS is liberal at n = 400 (flags most rows), so the KEY list
# is: Cook's D > 4/n, or meeting at least 3 of the 4 criteria.
key <- flagged |> filter(.cooksd > cut$cooks | n_flags >= 3)
write_csv(key, file.path(tab_dir, "assess_influence_key.csv"))

cat("\n==== KEY outliers / influential points (sorted by Cook's D) ====\n")
print(key |> select(id, depression, years_working, phys_activity, obesity,
                        .fitted, .std.resid, .hat, .cooksd, max_abs_dfbeta,
                        dfbeta_most_affected, n_flags, flagged_in_explore),
      n = Inf, width = Inf)

write_csv(infl,    file.path(tab_dir, "assess_influence_all.csv"))
write_csv(flagged, file.path(tab_dir, "assess_influence_flagged.csv"))

# Influence plots
top_ids <- infl |> slice_max(.cooksd, n = 6) |> pull(id)
lab <- \(d) filter(d, id %in% top_ids)

p_idx <- (
  ggplot(infl, aes(id, .std.resid)) + geom_point(alpha = .5) +
    geom_hline(yintercept = c(-2, 2), linetype = 2, colour = "red") +
    geom_text(data = lab, aes(label = id), vjust = -.6, size = 3) +
    scale_y_continuous(expand = expansion(mult = c(.05, .15))) +   # room for the id labels
    labs(x = "id", y = "Std. deviance residual")
) / (
  ggplot(infl, aes(id, .hat)) + geom_point(alpha = .5) +
    geom_hline(yintercept = cut$hat, linetype = 2, colour = "red") +
    geom_text(data = lab, aes(label = id), vjust = -.6, size = 3) +
    scale_y_continuous(expand = expansion(mult = c(.05, .15))) +   # room for the id labels
    labs(x = "id", y = "Leverage (hat)")
) / (
  ggplot(infl, aes(id, .cooksd)) + geom_segment(aes(xend = id, yend = 0), alpha = .5) +
    geom_hline(yintercept = cut$cooks, linetype = 2, colour = "red") +
    geom_text(data = lab, aes(label = id), vjust = -.6, size = 3) +
    scale_y_continuous(expand = expansion(mult = c(.05, .15))) +   # room for the id labels
    labs(x = "id", y = "Cook's distance")
)
save_fig(p_idx, "assess_influence_index_plots", w = 9, h = 9)

p_bubble <- ggplot(infl, aes(.hat, .std.resid, size = .cooksd, colour = obesity)) +
  geom_point(alpha = .5) +
  geom_vline(xintercept = cut$hat, linetype = 2) +
  geom_hline(yintercept = c(-2, 2), linetype = 2) +
  geom_text(data = lab, aes(label = id), size = 3, colour = "black", vjust = -1) +
  scale_colour_manual(values = pal_ob) +
  labs(x = "Leverage (hat)", y = "Std. deviance residual", size = "Cook's D", colour = NULL)
save_fig(p_bubble, "assess_influence_bubble")

p_dfb <- infl |>
  select(id, all_of(names(dfb))) |>
  pivot_longer(-id, names_to = "coefficient", values_to = "dfbetas") |>
  mutate(coefficient = str_remove(coefficient, "^dfb_")) |>
  ggplot(aes(id, dfbetas)) +
  geom_point(alpha = .4, size = .8) +
  geom_hline(yintercept = c(-1, 1) * cut$dfbetas, linetype = 2, colour = "red") +
  ggrepel::geom_text_repel(data = \(d) filter(d, abs(dfbetas) > 0.3), aes(label = id),
                           size = 2.8, seed = 2026) +
  scale_y_continuous(expand = expansion(mult = c(.05, .12))) +
  facet_wrap(~ coefficient) +
  labs(x = "id", y = "DFBETAS")
save_fig(p_dfb, "assess_dfbetas", w = 10, h = 6)

cat("\nAssess complete.\n")
