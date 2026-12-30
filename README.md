# Logistic regression: depression, physical activity and obesity

GDT500 Multivariable Analysis, continuous assessment (Dataset 2: logistic regression).
The project follows the RREAAAPP framework (Reason, Read, Explore, Assume, Apply, Assess,
Present, Publish), with the six modelling steps for multiple logistic regression placed inside it.
See `IMPLEMENTATION.md` for the plan and `CLAUDE.md` for conventions.

**Group members:**
- Dr. Mohd Sharif bin Mohd Ali (24203196)
- Dr. Nurul Nadjwa binti Mohamed Shokri (24203297)
- Dr. Lailatul Nur binti Noor Azmi (24203200)
- Dr. Nur Ainatun Nadrah binti Mizam (24203207)

**GitHub repository:** https://github.com/SareepSP/logistic-regression-analysis-assignment

**Rendered report (Posit Connect Cloud):** https://01a296dc-57f7-91a0-b675-fc1aa3c109a8.share.connect.posit.cloud

## Main finding

Physical activity was associated with lower odds of depression only in non-obese adults
(OR 0.79 per point, 95% CI 0.69–0.92). In obese adults there was no evidence of an
association (OR 1.05, 95% CI 0.88–1.25). The interaction was significant (LR test p = 0.015), and
this finding held when influential observations were removed. The data are simulated and
cross-sectional in design, so these are associations, not causes.

## Repository structure

```
report.qmd                  Quarto report (runs every script; rendered on Posit Connect)
manifest.json               R package versions for Posit Connect (rsconnect::writeManifest)
scripts/
  01_generate_data.R        Part A  simulate the data (n = 400, seed 2026)
  02_read_clean.R           Read    import, clean names, label factors
  03_explore.R              Explore summaries, plots, correlations, flags
  04_models.R               Apply   simple, Model 1, Model 2, LR test
  05_assess.R               Assess  linearity, VIF, GOF, ROC, influence
  06_present.R              Present final tables, interaction plot, sensitivity fit
data/raw/depression_data.csv    the simulated dataset (never edited by hand)
data/processed/                 labelled data (.rds)
outputs/figures, outputs/tables, outputs/models    script outputs
docs/                       step-by-step write-ups (Reason, Assume, Results, Interpretation)
```

## How to reproduce

Requires R ≥ 4.6 and Quarto ≥ 1.4. Open `PracticalMLogRegression.Rproj`, then run:

```r
source("scripts/01_generate_data.R")   # optional: re-creates data/raw/depression_data.csv
# Rendering the report runs scripts 02-06 in order
quarto::quarto_render("report.qmd")    # or in a terminal: quarto render report.qmd
```

Packages: tidyverse, here, janitor, broom, broom.helpers, gtsummary, gt, patchwork,
corrplot, car, ResourceSelection, pROC, mgcv, ggrepel. Exact versions are in `manifest.json`.

## Use of generative AI

The assignment asks for data generation with a generative AI tool. This project used **Claude
(Anthropic), through Claude Code**, and its use went beyond data generation: the tool drafted the
simulation code, the analysis scripts, the report text and the interpretation, and searched for
the background literature. The group chose the simulation design options and directed each step,
and is responsible for the submitted work. `CLAUDE.md` holds the working instructions given to
the tool, and `IMPLEMENTATION.md` holds the decisions log.

## Data generation

Script: `scripts/01_generate_data.R` → `data/raw/depression_data.csv`
(n = 400, `set.seed(2026)`, R 4.6.2, tidyverse).

### Variables and coding

| Variable | Type | Coding / range |
|---|---|---|
| `id` | integer | 1–400 |
| `depression` | binary outcome | 0 = not depressed, **1 = depressed** (outcome of interest) |
| `years_working` | continuous | 0–40 years, 1 decimal |
| `phys_activity` | continuous | 0–10 score, 1 decimal |
| `obesity` | binary | **0 = not obese (reference)**, 1 = obese |

### How the covariates were simulated

- **obesity**: Bernoulli(0.30).
- **years_working**: 40 × Beta(2, 3.2). Right-skewed (mean ≈ 15 years), like a real
  workforce with more early-career staff, and bounded in 0–40 by construction.
- **phys_activity**: generated on the logit scale and mapped back to 0–10, so it cannot
  leave the range. Its mean is 5.5, lowered by 1.2 points for obese people and by
  0.03 points per year worked above 15. This gives weak, realistic correlations
  (r ≈ −0.2 with obesity, r ≈ −0.1 with years worked) that are too small to cause
  multicollinearity.

### True model

logit P(depressed) = β0 + β1·years_working + β2·phys_activity + β3·obesity + β4·(phys_activity × obesity)

| Term | True β | exp(β) | Why this value |
|---|---|---|---|
| Intercept β0 | 0.20 | 1.22 (odds) | Tuned by pre-simulation so that about 30% are depressed (realised: 29.8%). |
| years_working β1 | 0.04 | **1.04 per year**; 1.49 per 10 years | Assumed small, steady positive association (longer exposure to work stress). |
| phys_activity β2 | −0.40 | **0.67 per point** (non-obese) | Assumed inverse association: each extra point goes with about one-third lower odds in non-obese people. |
| obesity β3 | −0.80 | 0.45 | The obese vs non-obese contrast **at phys_activity = 0**. This is an extrapolation (almost nobody scores 0), so it should not be read alone; see the table below. |
| phys_activity × obesity β4 | +0.37 | **1.45** (ratio of ORs) | Assumed effect modification: almost no activity–depression association in obese people. Made large enough to be detected: about 84% power at n = 400 in 1,000 pre-simulations. |

**Expected odds ratios that a reader will actually interpret:**

| Quantity | Calculation | Expected OR |
|---|---|---|
| +1 PA point, not obese | exp(β2) | 0.67 |
| +1 PA point, obese | exp(β2 + β4) = exp(−0.03) | 0.97 (≈ no association) |
| Obese vs not obese, PA = 2 | exp(β3 + 2β4) | 0.94 |
| Obese vs not obese, PA = 5 | exp(β3 + 5β4) | 2.86 |
| Obese vs not obese, PA = 8 | exp(β3 + 8β4) | 8.67 |
| +10 years worked | exp(10β1) | 1.49 |

So, by design, the obesity–depression association is strongest among active people, because the
inverse activity–depression association exists only in the non-obese.
A main-effects-only model (Model 1) will average the two PA slopes, giving an OR between
0.67 and 0.97, and will hide this pattern.

### Planted unusual observations

To give the influence analysis real targets, 4 randomly chosen rows were overwritten with
values that go against the true model. All stay inside the valid ranges:

| id | years_working | phys_activity | obesity | depression | Why unusual |
|---|---|---|---|---|---|
| 42 | 1.5 | 9.8 | 0 | 1 | very active, new, non-obese, yet depressed (true p ≈ 0.03) |
| 57 | 0.8 | 9.6 | 0 | 1 | same pattern (true p ≈ 0.03) |
| 100 | 39.2 | 0.4 | 1 | 0 | obese, inactive, near retirement, not depressed (true p ≈ 0.72) |
| 179 | 0.3 | 9.9 | 1 | 1 | most active obese person, depressed (true p ≈ 0.29); high leverage on the interaction |

These rows are also the observed minimum and maximum of both continuous variables.

### Checks (output of the script)

| Check | Result |
|---|---|
| years_working range | 0.3 – 39.2 (none outside 0–40) |
| phys_activity range | 0.4 – 9.9 (none outside 0–10) |
| % obese | 28.5% |
| % depressed | 29.8% |
| Missing values | 0 |
