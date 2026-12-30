# Step 3 — Results

RREAAAPP: results of **Explore, Assume, Apply and Assess**. This step reports the
numbers, tables and figures only. What they mean, the sensitivity fit and the final
presentation come in Step 4 (Interpretation / Present).

Source scripts: `scripts/02_read_clean.R` – `scripts/05_assess.R`. All tables are in
`outputs/tables/`, all figures in `outputs/figures/`.
CI = 95% confidence interval (profile likelihood unless stated); OR = exp(b).

---

## 3.1 Explore (Brief Part B)

### Data received
400 participants, 5 variables, no missing values, no duplicate ids or rows.
All values are within range (years_working 0.3–39.2; phys_activity 0.4–9.9).

### Table 1. Characteristics of participants by depression status

| Characteristic | Overall (n = 400) | Not depressed (n = 281) | Depressed (n = 119) | p-value |
|---|---|---|---|---|
| **Years working** | | | | 0.010ᵃ |
| Mean (SD) | 16.0 (7.9) | 15.3 (7.5) | 17.5 (8.6) | |
| Median (Q1, Q3) | 15.6 (9.6, 21.7) | 14.4 (9.4, 20.7) | 18.9 (11.2, 23.6) | |
| **Physical activity score (0–10)** | | | | 0.001ᵃ |
| Mean (SD) | 5.0 (2.1) | 5.3 (2.1) | 4.5 (2.1) | |
| Median (Q1, Q3) | 5.0 (3.5, 6.5) | 5.2 (3.8, 6.7) | 4.5 (3.0, 5.8) | |
| **Obesity**, n (%) | | | | < 0.001ᵇ |
| Not obese | 286 (71.5) | 216 (76.9) | 70 (58.8) | |
| Obese | 114 (28.5) | 65 (23.1) | 49 (41.2) | |

ᵃ Wilcoxon rank-sum test; ᵇ Pearson χ² test. Column % shown.
Source: `explore_table1.html`, `explore_continuous_summary.csv`.

Overall, **119 of 400 (29.8%)** were depressed and **114 (28.5%)** were obese.

### Continuous variables (`explore_continuous_summary.csv`)

| Variable | Mean | SD | Median | IQR | Min | Max |
|---|---|---|---|---|---|---|
| Years working | 16.0 | 7.91 | 15.6 | 12.1 | 0.3 | 39.2 |
| Physical activity | 5.05 | 2.10 | 5.0 | 3.0 | 0.4 | 9.9 |

- **Years working** is mildly right-skewed (mean > median). **Physical activity** is roughly
  symmetric (`explore_histograms.png`).
- **Physical activity by obesity**: mean 5.20 (SD 2.06) in non-obese vs 4.67 (SD 2.16) in
  obese people. Both groups cover almost the whole 0–10 range (`explore_pa_density_by_obesity.png`).
- **Years working by obesity**: 15.8 vs 16.3 years (`explore_boxplots.png`).

### Depression by obesity (`explore_crosstab_obesity_depression.csv`)

| | Not depressed | Depressed | % depressed |
|---|---|---|---|
| Not obese (n = 286) | 216 | 70 | 24.5 |
| Obese (n = 114) | 65 | 49 | 43.0 |

### Observed % depressed by physical-activity group and obesity (`explore_observed_pct_depressed.png`)

| PA group | Not obese: n | Not obese: % depressed | Obese: n | Obese: % depressed |
|---|---|---|---|---|
| 0–2 | 18 | 44.4 | 14 | 42.9 |
| >2–4 | 70 | 34.3 | 33 | 39.4 |
| >4–6 | 97 | 23.7 | 35 | 48.6 |
| >6–8 | 72 | 13.9 | 25 | 44.0 |
| >8–10 | 29 | 17.2 | 7 | 28.6 |

In non-obese people the % depressed falls as PA rises. In obese people it is about
39–49% up to PA = 8. The top group is an exception (28.6%), but it is only 2 of 7 people
(exact 95% CI 4–71%).

### Correlations (`explore_correlation_matrix.png`)

| Pair | Pearson r | Spearman ρ |
|---|---|---|
| years_working – phys_activity | −0.254 (95% CI −0.344 to −0.160; p < 0.001) | −0.225 |
| years_working – obese (point-biserial) | 0.025 | 0.011 |
| phys_activity – obese (point-biserial) | −0.113 | −0.107 |

### Flags raised in Explore (listed, not acted on; `explore_flags.csv`)

Applied to the whole sample, the 1.5 × IQR rule flagged no outliers. Applied within depression
groups, as in the box plots, it flags one: id 100 (39.2 years, not depressed), already listed
below. Nine rows were flagged for unusual combinations
or boundary values:

| id | Depression | Years | PA | Obesity | Reason flagged |
|---|---|---|---|---|---|
| 42 | depressed | 1.5 | 9.8 | not obese | very active non-obese, depressed; boundary value |
| 57 | depressed | 0.8 | 9.6 | not obese | very active non-obese, depressed; boundary value |
| 189 | depressed | 16.8 | 9.1 | not obese | very active non-obese, depressed |
| 100 | not depressed | 39.2 | 0.4 | obese | inactive obese, not depressed; boundary value (both variables) |
| 179 | depressed | 0.3 | 9.9 | obese | highest PA among obese; boundary value |
| 324 | not depressed | 6.8 | 9.1 | obese | top 2% of PA among obese |
| 357 | not depressed | 5.1 | 9.0 | obese | top 2% of PA among obese |
| 20 | not depressed | 0.9 | 5.9 | not obese | boundary value (years < 1) |
| 170 | not depressed | 20.5 | 9.7 | not obese | boundary value (PA > 9.5) |

---

## 3.2 Assume (`docs/02_assume.md`)

The method assumes Y | x ~ Bernoulli(π) with logit(π) linear in the covariates.

| # | Assumption | Result before modelling |
|---|---|---|
| A1 | Binary outcome, event = 1 | Met: 2 levels, "depressed" modelled |
| A2 | Independent observations | Met by design: one row per person, unique ids, no clustering |
| A5 | Adequate sample size | 119 events, 281 non-events. Events per parameter = 119 / 4 = **29.8** (≥ 10). Both models converged in 4 iterations. |

A3, A4, A6 and A7 were checked after fitting (Section 3.4).

---

## 3.3 Apply (Brief Part C; Modelling Steps 1, 2, 4)

### Step 1 — Simple logistic regression (crude ORs; `apply_simple_models.csv`)

| Variable | b | SE | Crude OR (95% CI) | Wald p | LR p | Passes p < 0.25 |
|---|---|---|---|---|---|---|
| Years working (per year) | 0.035 | 0.014 | 1.04 (1.01, 1.06) | 0.012 | 0.011 | Yes |
| Physical activity (per point) | −0.170 | 0.054 | 0.84 (0.76, 0.94) | 0.002 | 0.001 | Yes |
| Obesity (obese vs not obese) | 0.844 | 0.234 | 2.33 (1.47, 3.68) | < 0.001 | < 0.001 | Yes |

### Step 2 — Multiple logistic regression, Model 1 (main effects)

All three variables entered ("enter" method). The drop-one LR tests were years p = 0.067,
PA p = 0.023, obesity p = 0.001.

### Step 4 — Interaction, Model 2 (+ phys_activity × obesity)

### Table 2. Multiple logistic regression of depression (`apply_model_coefficients.csv`)

| Term | Model 1: b (SE) | Model 1: adj. OR (95% CI) | p | Model 2: b (SE) | Model 2: adj. OR (95% CI) | p |
|---|---|---|---|---|---|---|
| Intercept | −0.921 (0.436) | 0.40 (0.17, 0.93) | 0.035 | −0.453 (0.477) | 0.64 (0.25, 1.62) | 0.342 |
| Years working | 0.027 (0.015) | 1.03 (1.00, 1.06) | 0.068 | 0.029 (0.015) | 1.03 (1.00, 1.06) | 0.052 |
| Physical activity | −0.128 (0.057) | 0.88 (0.79, 0.98) | 0.024 | −0.233 (0.073) | 0.79 (0.68, 0.91) | 0.002 |
| Obese | 0.789 (0.239) | 2.20 (1.38, 3.52) | < 0.001 | −0.511 (0.587) | 0.60 (0.19, 1.89) | 0.384 |
| PA × obese | – | – | – | 0.278 (0.115) | 1.32 (1.05, 1.66) | 0.016 |

In Model 2, the "Physical activity" row is the PA effect in **non-obese** people, and the
"Obese" row is the obesity effect at **PA = 0**.

### Model comparison (`apply_fit_statistics.csv`)

| | Model 1 | Model 2 |
|---|---|---|
| Residual deviance (df) | 462.73 (396) | 456.84 (395) |
| Null deviance (df) | 486.98 (399) | 486.98 (399) |
| Log-likelihood | −231.4 | −228.4 |
| AIC | 470.7 | **466.8** |
| BIC | 486.7 | 486.8 |
| McFadden R² | 0.050 | 0.062 |
| Cox–Snell R² | 0.059 | 0.073 |
| Nagelkerke R² | 0.084 | 0.103 |
| **LR test, Model 2 vs 1** | | χ² = 5.89, df = 1, **p = 0.015** |

By the decision rule in Step 1 (H4 rejected), **Model 2 is the preliminary final model**.

### Table 3. Effects within each group from Model 2 (Wald 95% CI; `apply_model2_stratum_effects.csv`)

| Effect | b (SE) | OR (95% CI) | p |
|---|---|---|---|
| PA +1 point, **not obese** | −0.233 (0.073) | 0.79 (0.69, 0.92) | 0.002 |
| PA +1 point, **obese** | 0.045 (0.090) | 1.05 (0.88, 1.25) | 0.622 |
| Obese vs not obese at PA = 2 | 0.044 (0.388) | 1.04 (0.49, 2.24) | 0.911 |
| Obese vs not obese at PA = 5 | 0.876 (0.240) | 2.40 (1.50, 3.85) | < 0.001 |
| Obese vs not obese at PA = 8 | 1.711 (0.449) | 5.52 (2.29, 13.3) | < 0.001 |

### Hypotheses (from Step 1)

| | Test | Result |
|---|---|---|
| H1 years working | Wald, Model 1 | OR 1.03, p = 0.068 → H₀ not rejected |
| H2 physical activity | Wald, Model 1 | OR 0.88, p = 0.024 → H₀ rejected |
| H3 obesity | Wald, Model 1 | OR 2.20, p < 0.001 → H₀ rejected |
| H4 PA × obesity | Wald, Model 2 / LR test | p = 0.016 / p = 0.015 → H₀ rejected |

---

## 3.4 Assess (Brief Part D; Modelling Steps 3 and 5)

### A4 — Multicollinearity (Step 3; `assess_vif.csv`)

| Term | VIF, Model 1 | GVIF, Model 2 (PA centred) |
|---|---|---|
| Years working | 1.06 | 1.07 |
| Physical activity | 1.06 | 1.71 |
| Obesity | 1.01 | 1.03 |
| PA × obesity | – | 1.71 |

- **Uncentred Model 2:** the VIFs are 6.1 (obesity) and 6.8 (PA × obesity). This is structural
  collinearity between a main effect and its own product term. Centring PA removes it, and the
  deviance is identical (456.84).
- **Correlation of estimates:** in Model 1 all slope pairs have |r| ≤ 0.23. In Model 2,
  obesity vs PA × obesity has r = −0.91, from the same structural source.
- **Standard errors:** no SE is unusually large (the largest slope SE is 0.587, for obesity at PA = 0).

### A3 — Linearity in the logit

| Check | Years working | Physical activity |
|---|---|---|
| Box–Tidwell x·ln(x) term | b = 0.099, **p = 0.029** | b = −0.005, p = 0.982 |
| Box–Tidwell joint LR test (both terms) | p = 0.090 | |
| GAM smooth, effective df (edf) | 2.30, p = 0.093 | Not obese: 1.00 (p = 0.001). Obese: 1.00 (p = 0.632) |

- Physical activity: edf = 1.00 in both obesity groups means the smooth is a straight line.
- Years working: edf = 2.3, with an individual Box–Tidwell p of 0.029. The empirical logit plot
  (`assess_linearity_empirical_logit.png`) is flat below about 15 years and rises above it.
- Figures: `assess_linearity_empirical_logit.png`, `assess_linearity_gam.png`.

### A6 — What the model left out (`assess_added_terms.csv`)

Each term was added to Model 2 one at a time:

| Added term | LR χ² | df | p | ΔAIC |
|---|---|---|---|---|
| years_working² | 2.57 | 1 | 0.109 | −0.6 |
| phys_activity² | 0.17 | 1 | 0.679 | +1.8 |
| years_working × obesity | 0.19 | 1 | 0.664 | +1.8 |
| **years_working × phys_activity** | **7.33** | 1 | **0.007** | **−5.3** |
| years × PA × obesity (+ years × PA) | 7.50 | 2 | 0.024 | −3.5 |

Binned residual plots against fitted probability, years working and PA (`assess_binned_residuals.png`).

### Step 5 — Goodness of fit (`assess_goodness_of_fit.csv`)

| | Model 1 | Model 2 |
|---|---|---|
| Hosmer–Lemeshow χ² (df = 8) | 9.89, p = 0.273 | 8.39, p = 0.396 |
| AUC (95% CI) | 0.664 (0.606, 0.721) | 0.677 (0.620, 0.735) |
| Accuracy at cut-off 0.5 | 70.2% | 71.2% |
| Sensitivity at 0.5 | 9.2% | 10.9% |
| Specificity at 0.5 | 96.1% | 96.8% |

**Classification table, Model 2 (cut-off 0.5):**

| Observed \ Predicted | Depressed | Not depressed | Total |
|---|---|---|---|
| Depressed | 13 | 106 | 119 |
| Not depressed | 9 | 272 | 281 |

- **Hosmer–Lemeshow observed vs expected, Model 2** (`assess_hosmer_lemeshow_table.csv`): the
  largest gaps are in decile 4 (5 observed vs 9.3 expected depressed) and decile 5 (15 vs 10.8).
- **Predicted probabilities** range from 0.06 to 0.55. No one is predicted above 0.55.
- **Figures**: `assess_roc.png`, `assess_calibration.png`.

### A7 — Outliers and influential points (Model 2; `assess_influence_*.csv`)

Cut-offs: |standardised deviance residual| > 2; leverage > 2k/n = 0.025; Cook's D > 4/n = 0.01;
|DFBETAS| > 2/√n = 0.10.

| Criterion | Observations flagged |
|---|---|
| \|std. residual\| > 2 | 7 |
| Leverage > 0.025 | 35 |
| Cook's D > 0.01 | 14 |
| \|DFBETAS\| > 0.10 | 76 |
| \|DFBETAS\| > 1 | 0 |
| Any criterion | 81 |

### Table 4. Key outliers and influential points (Cook's D > 4/n or ≥ 3 criteria; `assess_influence_key.csv`)

| id | Dep. | Years | PA | Obesity | Fitted p | Std. resid | Leverage | Cook's D | Max \|DFBETAS\| (coefficient) | In Explore flags |
|---|---|---|---|---|---|---|---|---|---|---|
| 42 | yes | 1.5 | 9.8 | not obese | 0.063 | 2.36 | 0.011 | 0.034 | 0.32 (PA) | ✓ |
| 57 | yes | 0.8 | 9.6 | not obese | 0.065 | 2.35 | 0.011 | 0.033 | 0.31 (PA) | ✓ |
| 179 | yes | 0.3 | 9.9 | obese | 0.374 | 1.45 | 0.063 | 0.024 | 0.23 (PA × obese) | ✓ |
| 189 | yes | 16.8 | 9.1 | not obese | 0.110 | 2.11 | 0.012 | 0.020 | 0.29 (PA) | ✓ |
| 100 | no | 39.2 | 0.4 | obese | 0.546 | −1.30 | 0.061 | 0.017 | 0.18 (obese) | ✓ |
| 287 | yes | 9.3 | 8.4 | not obese | 0.105 | 2.13 | 0.009 | 0.016 | 0.23 (PA) | |
| 108 | yes | 1.2 | 6.9 | not obese | 0.116 | 2.08 | 0.009 | 0.014 | 0.19 (years) | |
| 114 | yes | 12.2 | 8.1 | not obese | 0.120 | 2.07 | 0.009 | 0.013 | 0.21 (PA) | |
| 355 | yes | 3.9 | 6.9 | not obese | 0.125 | 2.05 | 0.008 | 0.012 | 0.15 (years) | |
| 194 | yes | 17.3 | 1.0 | obese | 0.396 | 1.38 | 0.035 | 0.011 | 0.18 (obese) | |
| 398 | yes | 21.7 | 0.8 | obese | 0.425 | 1.33 | 0.038 | 0.011 | 0.18 (obese) | |
| 200 | yes | 17.4 | 7.7 | not obese | 0.149 | 1.96 | 0.009 | 0.010 | 0.19 (PA) | |
| 91 | no | 27.7 | 7.7 | obese | 0.544 | −1.28 | 0.039 | 0.010 | 0.13 (years) | |

- **The 5 most influential rows** (42, 57, 179, 189, 100) are all among the 9 rows flagged in
  Explore. Four of them (42, 57, 100, 179) are the planted observations documented in `README.md`.
- **Largest values**: the highest Cook's D is 0.034 (id 42), and the highest leverage is 0.063
  (id 179, then id 100 at 0.061).
- **Figures**: `assess_influence_index_plots.png`, `assess_influence_bubble.png`, `assess_dfbetas.png`.

---

## 3.5 Items carried to Step 4 (Interpretation / Present)

1. **Sensitivity fit**: refit Model 2 without the key influential points (at least ids 42, 57,
   179, 189 and 100) and compare the coefficients, ORs and interaction p-value.
2. **Years × PA term** (p = 0.007) and the possible non-linearity of years working
   (Box–Tidwell p = 0.029): check whether they remain after the sensitivity fit, then discuss.
3. **Low sensitivity at cut-off 0.5** and a modest AUC (0.68): discuss as model performance,
   not as a fit failure.
4. Interaction plot: predicted P(depression) vs PA by obesity, from Model 2.
