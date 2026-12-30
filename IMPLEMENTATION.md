# IMPLEMENTATION.md — Plan and progress

Work proceeds **one step at a time**; each step waits for the user's go-ahead.

## 1. Framework mapping

The RREAAAPP framework is the outer structure. The 6 steps for modelling
multiple logistic regression sit inside it, and the 5 simplified
working steps group them. The right-hand column shows which part of the assignment
brief each piece satisfies.

| Working step | RREAAAPP | Modelling step | Brief part |
|---|---|---|---|
| **0. Data** | (pre-step) | – | A: data generation |
| **1. Reason** | Reason: research question, objectives, hypotheses from the brief and data structure | – | A (documentation) |
| **2. Analyse** | Read: import CSV, `janitor::clean_names()`, label factors, set reference levels | – | – |
| | Explore: summaries, plots, correlations; *flag* suspicious points only | – | B: EDA |
| | Assume: binary outcome, independence, linearity in the logit, no multicollinearity, no extreme influence | – | D (assumptions stated) |
| | Apply: simple → multiple → interaction | **Step 1** univariable analysis (simple logistic, p < 0.25 screen) · **Step 2** variable selection (preliminary main-effects model, Wald / LR tests) · **Step 4** add `phys_activity:obesity` (preliminary final model) | C: Model 1, Model 2 |
| | Assess: assumptions, what the model left out, outliers / influence | **Step 3** multicollinearity (VIF, SEs) · **Step 5** goodness-of-fit (Hosmer–Lemeshow, classification table, ROC/AUC) · linearity in logit (Box–Tidwell / smoothed logit), Cook's D, DFBETAS, leverage | D: model checking |
| **3. Result** | Results of Explore, Assume, Apply, Assess written up as numbers, tables and figures | Steps 1–5 outputs | B, C, D |
| **4. Interpretation** | Present: final tables (OR, 95% CI, p, AIC, pseudo-R²), interaction plot of predicted probability vs PA by obesity, **sensitivity fit** without influential points, model comparison | **Step 6** establish final model | E: results & interpretation |
| **5. Publish** | Publish: Quarto document → Posit Connect; code + data → GitHub | – | Submission requirements |

## 2. Progress

- [x] **Step 0 — Data generation**
  - `scripts/01_generate_data.R` → `data/raw/depression_data.csv`
  - n = 400, 28.5% obese, 29.8% depressed, all ranges valid, 4 planted unusual rows
  - True coefficients documented in `README.md`
- [x] **Step 1 — Reason** (research question, objectives, hypotheses)
  - `docs/01_reason.md`: data structure and variable roles, research question,
    general + 5 specific objectives, hypotheses H1–H4, decision rule for the interaction
- [x] **Step 2 — Analyse** (Read, Explore, Assume, Apply, Assess scripts)
  - Read: `02_read_clean.R` → `data/processed/depression_clean.rds` (no missing, no duplicates)
  - Explore: `03_explore.R` → 7 figures, summary tables, Table 1, correlations, 9 rows flagged
  - Assume: `docs/02_assume.md` (Bernoulli/logit; assumptions A1–A7 and how each is checked)
  - Apply: `04_models.R` → simple models, Model 1, Model 2, LR test, stratum-specific ORs
  - Assess: `05_assess.R` → VIF, Box–Tidwell, GAM, added terms, HL, ROC, calibration,
    residuals, leverage, Cook's D, DFBETAS; key influential list (13 rows)
  - Outputs are only written, not yet interpreted; the write-up is Step 3
- [x] **Step 3 — Result**
  - `docs/03_results.md`: Table 1 (by depression), Explore summaries and flags, assumption
    status, crude ORs, Table 2 (Models 1 and 2), model comparison, Table 3 (effects within
    each group), hypothesis results H1–H4, VIF, linearity, added terms, GOF, Table 4 (key
    influential points), items carried to Step 4
- [x] **Step 4 — Interpretation** (Present + sensitivity fit)
  - `scripts/06_present.R`: Table 5 (final models), Table 6 (sensitivity), interaction plot,
    Model 1 vs 2 plot, forest plot, labelled influence plot, estimates vs truth,
    recheck of the Assess concerns
  - `docs/04_interpretation.md`: final model, effects within each group, model comparison,
    practical significance, influence and remedial measures, assumptions verdict,
    limitations, conclusion
- [x] **Step 5 — Publish** (GitHub + Posit Connect)
  - [x] `report.qmd` written and rendered locally without errors (runs scripts 02–06)
  - [x] `manifest.json` for Posit Connect Cloud; `.gitignore` excludes course PDFs and build output
  - [x] Local git repo on `main`, initial commit
  - [x] Pushed to the public GitHub repo https://github.com/SareepSP/logistic-regression-analysis-assignment
  - [x] Published on Posit Connect Cloud from GitHub (auto-publish on push): https://01a296dc-57f7-91a0-b675-fc1aa3c109a8.share.connect.posit.cloud

## 3. Planned scripts

| Script | Step | Content |
|---|---|---|
| `01_generate_data.R` | 0 | simulation + range checks ✅ |
| `02_read_clean.R` | Read | import, clean names, factors, save `data/processed/` |
| `03_explore.R` | Explore | descriptive tables, histograms, boxplots, scatter, bar, correlation matrix, flags |
| `04_models.R` | Apply | simple LR for each covariate; Model 1 (main effects); Model 2 (+ interaction); LR test |
| `05_assess.R` | Assess | VIF, linearity in logit, HL test, ROC, Cook's D, DFBETAS, leverage |
| `06_present.R` | Present | final tables, interaction plot, sensitivity fit |
| `report/*.qmd` | 3–5 | the write-up rendered for Posit Connect |

## 4. Decisions log

| Date | Decision |
|---|---|
| 2026-12-21 | Map the 6 modelling steps onto RREAAAPP (table above). |
| 2026-12-21 | Interaction made clearly detectable (≈84% power at n = 400 in pre-simulation). |
| 2026-12-21 | 4 unusual-but-in-range observations planted (ids 42, 57, 100, 179) for influence analysis. |
| 2026-12-21 | Covariates mildly correlated (obese → lower PA; longer service → slightly lower PA). |
| 2026-12-21 | Raw CSV stores 0/1 codes; labels applied in the Read step. |
| 2026-12-21 | Apply: "enter" method (all 3 covariates passed p < 0.25 screen and are required by the brief). Interaction LR p = 0.015 → Model 2 is the preliminary final model. |
| 2026-12-21 | Assess: influence cut-offs \|std resid\| > 2, hat > 2k/n, Cook's > 4/n, \|DFBETAS\| > 2/√n. The DFBETAS rule flags 76/400, so the key list = Cook's > 4/n or ≥ 3 criteria. |
| 2026-12-21 | Assess found but did NOT act on: years × PA interaction (LR p = 0.007) and Box–Tidwell signal for years (p = 0.03). To be discussed in Step 3, not added to the model. |
| 2026-12-21 | Present: final model = Model 2 on all 400 rows. Primary sensitivity fit = without the top 5 by Cook's D (all flagged in Explore before modelling). The "without 13" fit is an upper bound only. |
| 2026-12-21 | Present: years × PA and the years non-linearity are no longer significant once the top 5 are removed → not added to the model. |
| 2026-12-30 | Revision after review. Corrects the entry above: without the top 5, years × PA is weaker and borderline (b −0.018 → −0.015, p 0.007 → 0.054), not absent. It stays out of the model because it was not pre-specified; reported as exploratory. |
| 2026-12-30 | Revision after review: associational wording throughout, literature background with citations, AI-use statement, IQR rule scope stated, clipped plot labels fixed. No change to data, models or estimates. |
| 2026-12-21 | Reason: PA = main exposure, obesity = exposure + effect modifier, years_working = covariate/confounder. Two-sided tests, α = 0.05. If interaction significant → Model 2 with stratum-specific ORs. |
