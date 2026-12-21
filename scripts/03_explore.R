# =============================================================================
# 03_explore.R  —  RREAAAPP: EXPLORE   (Brief Part B)
#
# Purpose : Plot and tabulate. FLAG anything suspicious - do NOT act on it.
# Input   : data/processed/depression_clean.rds
# Output  : outputs/tables/explore_*.csv / .html
#           outputs/figures/explore_*.png
# =============================================================================

library(tidyverse)
library(here)
library(gtsummary)
library(patchwork)
library(corrplot)

dat <- readRDS(here("data", "processed", "depression_clean.rds"))

fig_dir <- here("outputs", "figures"); dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
tab_dir <- here("outputs", "tables");  dir.create(tab_dir, recursive = TRUE, showWarnings = FALSE)
save_fig <- function(p, name, w = 8, h = 5) {
  ggsave(file.path(fig_dir, paste0(name, ".png")), p, width = w, height = h, dpi = 300)
}

theme_set(theme_minimal(base_size = 12))
pal_dep <- c("not depressed" = "#4C72B0", "depressed" = "#DD8452")
pal_ob  <- c("not obese" = "#55A868", "obese" = "#C44E52")

# =============================================================================
# 1. SUMMARY STATISTICS
# =============================================================================

# 1a. Continuous: mean, SD, median, IQR (plus min/max for range checks)
cont_summary <- dat |>
  pivot_longer(c(years_working, phys_activity), names_to = "variable") |>
  group_by(variable) |>
  summarise(n = n(), mean = mean(value), sd = sd(value),
            median = median(value), q1 = quantile(value, .25),
            q3 = quantile(value, .75), iqr = IQR(value),
            min = min(value), max = max(value), .groups = "drop") |>
  mutate(across(where(is.double), \(x) round(x, 2)))
print(cont_summary)
write_csv(cont_summary, file.path(tab_dir, "explore_continuous_summary.csv"))

# Same, by depression status and by obesity status
cont_by <- function(group) {
  dat |>
    pivot_longer(c(years_working, phys_activity), names_to = "variable") |>
    group_by(variable, group = .data[[group]]) |>
    summarise(n = n(), mean = mean(value), sd = sd(value),
              median = median(value), iqr = IQR(value), .groups = "drop") |>
    mutate(grouping = group, across(where(is.double), \(x) round(x, 2)))
}
cont_grouped <- bind_rows(cont_by("depression"), cont_by("obesity"))
print(cont_grouped)
write_csv(cont_grouped, file.path(tab_dir, "explore_continuous_by_group.csv"))

# 1b. Categorical: frequencies and proportions
cat_summary <- dat |>
  pivot_longer(c(depression, obesity), names_to = "variable", values_to = "level") |>
  count(variable, level) |>
  group_by(variable) |>
  mutate(percent = round(100 * n / sum(n), 1)) |>
  ungroup()
print(cat_summary)
write_csv(cat_summary, file.path(tab_dir, "explore_categorical_summary.csv"))

# Cross-tab obesity x depression (row %)
xtab <- dat |>
  count(obesity, depression) |>
  group_by(obesity) |>
  mutate(row_percent = round(100 * n / sum(n), 1)) |>
  ungroup()
print(xtab)
write_csv(xtab, file.path(tab_dir, "explore_crosstab_obesity_depression.csv"))

# 1c. Table 1 (gtsummary): overall and by depression status
tbl1 <- dat |>
  select(-id) |>
  tbl_summary(
    by = depression,
    type = list(c(years_working, phys_activity) ~ "continuous2"),
    statistic = list(
      all_continuous2() ~ c("{mean} ({sd})", "{median} ({p25}, {p75})"),
      all_categorical() ~ "{n} ({p}%)"
    ),
    digits = all_continuous2() ~ 1
  ) |>
  add_overall() |>
  bold_labels()
gt::gtsave(as_gt(tbl1), file.path(tab_dir, "explore_table1.html"))

# =============================================================================
# 2. VISUALISATIONS
# =============================================================================

# 2a. Histograms of continuous variables
p_hist <- (
  ggplot(dat, aes(years_working)) +
    geom_histogram(binwidth = 2, boundary = 0, fill = "grey60", colour = "white") +
    labs(x = "Years working", y = "Count", title = "Years working")
) + (
  ggplot(dat, aes(phys_activity)) +
    geom_histogram(binwidth = 0.5, boundary = 0, fill = "grey60", colour = "white") +
    labs(x = "Physical activity score", y = "Count", title = "Physical activity")
)
save_fig(p_hist, "explore_histograms", w = 10, h = 4)

# 2b. Box plots of continuous variables by categorical variables
box_by <- function(x, g, pal, xlab, ylab) {
  ggplot(dat, aes(.data[[g]], .data[[x]], fill = .data[[g]])) +
    geom_boxplot(outlier.colour = "black", outlier.shape = 21, width = .6, alpha = .8) +
    geom_jitter(width = .15, alpha = .2, size = .8) +
    scale_fill_manual(values = pal, guide = "none") +
    labs(x = xlab, y = ylab)
}
p_box <- (box_by("years_working", "depression", pal_dep, NULL, "Years working") |
          box_by("phys_activity", "depression", pal_dep, NULL, "Physical activity")) /
         (box_by("years_working", "obesity", pal_ob, NULL, "Years working") |
          box_by("phys_activity", "obesity", pal_ob, NULL, "Physical activity"))
save_fig(p_box, "explore_boxplots", w = 9, h = 8)

# 2c. Scatter plot between continuous variables
p_scatter <- ggplot(dat, aes(years_working, phys_activity, colour = obesity)) +
  geom_point(alpha = .6) +
  geom_smooth(method = "loess", formula = y ~ x, se = FALSE) +
  scale_colour_manual(values = pal_ob) +
  labs(x = "Years working", y = "Physical activity score", colour = NULL)
save_fig(p_scatter, "explore_scatter_years_pa")

# 2d. Bar plots for categorical variables
p_bar <- (
  ggplot(dat, aes(depression, fill = depression)) + geom_bar() +
    geom_text(stat = "count", aes(label = after_stat(count)), vjust = -.3) +
    scale_fill_manual(values = pal_dep, guide = "none") + labs(x = NULL, y = "Count")
) + (
  ggplot(dat, aes(obesity, fill = obesity)) + geom_bar() +
    geom_text(stat = "count", aes(label = after_stat(count)), vjust = -.3) +
    scale_fill_manual(values = pal_ob, guide = "none") + labs(x = NULL, y = "Count")
) + (
  ggplot(dat, aes(obesity, fill = depression)) + geom_bar(position = "fill") +
    scale_y_continuous(labels = scales::percent) +
    scale_fill_manual(values = pal_dep) + labs(x = NULL, y = "Proportion", fill = NULL)
)
save_fig(p_bar, "explore_barplots", w = 11, h = 4)

# 2e. Extra: PA distribution in each obesity group (is there enough spread
#     of PA in both groups to estimate an interaction?)
p_pa_ob <- ggplot(dat, aes(phys_activity, fill = obesity)) +
  geom_density(alpha = .5) +
  scale_fill_manual(values = pal_ob) +
  labs(x = "Physical activity score", y = "Density", fill = NULL)
save_fig(p_pa_ob, "explore_pa_density_by_obesity")

# 2f. Extra: observed % depressed across PA groups, separately by obesity
#     (crude, descriptive look at a possible interaction - not a model)
obs_prop <- dat |>
  mutate(pa_group = cut(phys_activity, breaks = c(0, 2, 4, 6, 8, 10),
                        include.lowest = TRUE)) |>
  group_by(obesity, pa_group) |>
  summarise(n = n(), pct_depressed = 100 * mean(depression == "depressed"),
            .groups = "drop")
print(obs_prop)
write_csv(obs_prop, file.path(tab_dir, "explore_pct_depressed_by_pa_obesity.csv"))

p_obs <- ggplot(obs_prop, aes(pa_group, pct_depressed, colour = obesity, group = obesity)) +
  geom_line() + geom_point(aes(size = n)) +
  scale_colour_manual(values = pal_ob) +
  labs(x = "Physical activity group", y = "% depressed (observed)",
       colour = NULL, size = "n")
save_fig(p_obs, "explore_observed_pct_depressed")

# =============================================================================
# 3. CORRELATION MATRIX (continuous variables; obesity 0/1 added as
#    point-biserial for information)
# =============================================================================
cor_dat <- dat |>
  transmute(years_working, phys_activity, obese = as.integer(obesity == "obese"))
cor_pearson  <- cor(cor_dat, method = "pearson")
cor_spearman <- cor(cor_dat, method = "spearman")
print(round(cor_pearson, 3)); print(round(cor_spearman, 3))
cat("Pearson test years_working vs phys_activity:\n")
print(cor.test(dat$years_working, dat$phys_activity))

write_csv(as_tibble(round(cor_pearson, 3), rownames = "variable"),
          file.path(tab_dir, "explore_correlation_pearson.csv"))
write_csv(as_tibble(round(cor_spearman, 3), rownames = "variable"),
          file.path(tab_dir, "explore_correlation_spearman.csv"))

png(file.path(fig_dir, "explore_correlation_matrix.png"), width = 1600, height = 1600, res = 300)
corrplot(cor_pearson, method = "color", type = "upper", addCoef.col = "black",
         tl.col = "black", tl.srt = 45, diag = FALSE)
dev.off()

# =============================================================================
# 4. FLAGS - listed only, nothing is removed or changed
# =============================================================================
iqr_flag <- function(x) {
  q <- quantile(x, c(.25, .75)); f <- 1.5 * diff(q)
  x < q[1] - f | x > q[2] + f
}

flags <- dat |>
  group_by(obesity) |>
  mutate(pa_iqr_outlier_in_group = iqr_flag(phys_activity)) |>
  ungroup() |>
  mutate(
    years_iqr_outlier = iqr_flag(years_working),
    pa_iqr_outlier    = iqr_flag(phys_activity),
    # Unusual combinations, judged against the overall pattern in the plots
    # (very active but depressed / very inactive but not depressed)
    active_nonobese_depressed = obesity == "not obese" & phys_activity >= 9 &
                                depression == "depressed",
    inactive_obese_not_depressed = obesity == "obese" & phys_activity <= 1 &
                                   depression == "not depressed",
    extreme_pa_in_obese = obesity == "obese" &
                          phys_activity >= quantile(phys_activity[obesity == "obese"], .98),
    boundary_value = years_working < 1 | years_working > 39 |
                     phys_activity < 0.5 | phys_activity > 9.5
  ) |>
  filter(if_any(c(years_iqr_outlier:boundary_value, pa_iqr_outlier_in_group))) |>
  select(id, depression, years_working, phys_activity, obesity,
         years_iqr_outlier, pa_iqr_outlier, pa_iqr_outlier_in_group,
         active_nonobese_depressed, inactive_obese_not_depressed,
         extreme_pa_in_obese, boundary_value)

cat("\n==== FLAGGED observations (for follow-up in Assess; NOT removed) ====\n")
print(flags, n = Inf, width = Inf)
write_csv(flags, file.path(tab_dir, "explore_flags.csv"))

cat("\nExplore complete. Figures in outputs/figures, tables in outputs/tables.\n")
