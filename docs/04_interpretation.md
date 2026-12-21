# Step 4 — Interpretation (Present)

RREAAAPP: **Present**; Modelling Step 6 (establish the final model); Brief Part E.
Script: `scripts/06_present.R`. Numbers come from `docs/03_results.md` and the
`outputs/tables/present_*.csv` files.

## 4.1 Final model

**Model 2 fitted to all 400 participants** is the final model:

  logit P(depressed) = −0.453 + 0.029·years_working − 0.233·phys_activity − 0.511·obese
                       + 0.278·(phys_activity × obese)

Reasons:
1. **The interaction is real and stable.** LR test vs Model 1: χ² = 5.89, df = 1,
   p = 0.015. AIC falls from 470.7 to 466.8. The interaction stays significant in every
   sensitivity fit (p = 0.011 and p < 0.001).
2. **The model fits adequately.** Hosmer–Lemeshow p = 0.40. There is no important
   non-linearity or collinearity once the influential points are taken into account (4.5).
3. **No observation was dropped.** The influential points are valid, in-range values with
   no evidence of data error, so they stay in the main analysis. The sensitivity fit shows
   how much they matter.

Reader-facing outputs:

| Output | File |
|---|---|
| Table 5: final regression table (Models 1 and 2, OR, 95% CI, p, AIC, BIC, pseudo-R²) | `outputs/tables/present_table_final_models.html` |
| Table 6: sensitivity analysis | `outputs/tables/present_table_sensitivity.html` |
| Figure: interaction plot (predicted probability vs PA by obesity, with 95% CI and observed proportions) | `outputs/figures/present_interaction_plot.png` |
| Figure: Model 1 vs Model 2 predictions | `outputs/figures/present_model1_vs_model2.png` |
| Figure: forest plot of effects within each group (full vs sensitivity fits) | `outputs/figures/present_forest_sensitivity.png` |
| Figure: labelled influence plot | `outputs/figures/present_influence_plot.png` |
| Figure: estimates vs true coefficients | `outputs/figures/present_estimates_vs_truth.png` |

## 4.2 Main effects and the interaction

Because Model 2 contains an interaction, its "main effect" coefficients are **conditional**,
so they are interpreted through the effects within each group (Table 3).

**Physical activity**
- **Not obese:** each 1-point increase in activity score lowers the odds of depression by
  about 21% (adjusted OR 0.79, 95% CI 0.69–0.92, p = 0.002), adjusting for years working.
- **Obese:** activity shows no association with depression (OR 1.05, 95% CI 0.88–1.25,
  p = 0.62). The CI rules out a protective effect as large as in the non-obese group.

**Obesity**
How much obesity matters depends on activity level:
- **At low activity (PA = 2):** obese and non-obese people have similar odds (OR 1.04,
  95% CI 0.49–2.24).
- **At average activity (PA = 5):** obese people have 2.4 times the odds of depression
  (95% CI 1.50–3.85).
- **At high activity (PA = 8):** the odds are 5.5 times higher (95% CI 2.29–13.3).

The Model 2 obesity coefficient (OR 0.60, p = 0.38) is the obesity effect at PA = 0. Almost
nobody has that score, so it is **not** interpreted on its own.

**Interaction term**
The ratio of ORs is 1.32 (95% CI 1.05–1.66). Each extra point of activity multiplies the obese
vs non-obese OR by 1.32. In other words, the protective slope of activity is flattened in obese
people (b = −0.233 + 0.278 = +0.045).

**Years working**
Each additional 10 years of work raises the odds of depression by 34% (OR 1.34, 95% CI
1.00–1.79, p = 0.052). The evidence is borderline in the full data. It becomes clearer
(OR 1.46, p = 0.014) once the most influential points are removed (4.5).

**Hypotheses (Step 1)**
- **H2, H3 and H4 rejected.** Activity and obesity are associated with depression, but their
  effects **cannot** be summarised by single ORs because of the interaction (H4).
- **H1 not rejected** at α = 0.05 in the main analysis. The direction (OR > 1) is consistent
  across all fits.

## 4.3 Model with vs without the interaction

| | Model 1 | Model 2 |
|---|---|---|
| PA effect | One OR: 0.88 (0.79–0.98) for everyone | 0.79 in non-obese, 1.05 in obese |
| Obesity effect | One OR: 2.20 (1.38–3.52) | 1.04 at PA 2 → 2.40 at PA 5 → 5.52 at PA 8 |
| AIC / Nagelkerke R² | 470.7 / 0.084 | 466.8 / 0.103 |
| Hosmer–Lemeshow p | 0.27 | 0.40 |
| AUC | 0.664 | 0.677 |

Model 1 is **not wrong on average, but it is misleading**:
- **It averages two different slopes.** Its single PA OR of 0.88 understates the benefit
  for non-obese people (0.79) and overstates it for obese people (1.05).
- **It gives one constant OR for obesity**, whereas the true contrast grows with activity
  level (`present_model1_vs_model2.png`).

The gain in model fit is modest (ΔAIC = 3.9), but the substantive conclusions differ, which is
why Model 2 is preferred.

## 4.4 Practical significance

Predicted probability of depression, with years working fixed at the mean (16 years):

| Physical activity score | Not obese | Obese | Difference (percentage points) |
|---|---|---|---|
| 2 (low) | 38.7% | 39.8% | +1.1 |
| 5 (average) | 23.9% | 43.0% | +19.1 |
| 8 (high) | 13.5% | 46.3% | +32.8 |

- **Non-obese people:** going from low to high activity (2 → 8) is linked to an absolute fall of
  about **25 percentage points** in the probability of depression (39% → 14%), a public-health
  meaningful difference.
- **Obese people:** the same rise in activity brings no benefit (40% → 46%, not significant).
  Promoting activity alone would therefore not be expected to lower depression risk in this
  group. Other drivers (for example weight stigma, body image, comorbidity) may need to be
  addressed too. These are hypotheses for further study; the data do not show them.
- **Years working:** at average activity in a non-obese person, risk rises from 19% after
  5 years to 35% after 35 years.
- **Explained variation is small** (Nagelkerke R² = 0.10; AUC = 0.68). The model is useful for
  describing **associations**, not for **screening** individuals. At the 0.5 cut-off it finds only
  11% of depressed people. Even the best (Youden) cut-off of 0.26 reaches only 80% sensitivity
  with 53% specificity.

## 4.5 Influential points and the sensitivity fit

### What was found
- **Top 5 points:** ids 42, 57, 179, 189 and 100 have the largest Cook's D (0.017–0.034).
  - 42, 57, 189: very active, non-obese, yet depressed. They pull the PA slope towards zero.
  - 179: the most active obese person, depressed. Highest leverage (0.063); pulls the interaction.
  - 100: obese, almost inactive and near retirement, not depressed. High leverage on the obesity term.
- **No DFBETAS exceeded 1**, so no single point reverses or removes any effect.

### Sensitivity fit (Table 6; `present_forest_sensitivity.png`)

| Effect (OR, 95% CI) | Full data (n = 400) | Without top 5 (n = 395) | Without 13 key points (n = 387) |
|---|---|---|---|
| PA +1, not obese | 0.79 (0.69–0.92) | 0.74 (0.63–0.86) | 0.67 (0.57–0.80) |
| PA +1, obese | 1.05 (0.88–1.25) | 1.01 (0.84–1.21) | 1.07 (0.88–1.30) |
| Obese vs not, PA = 5 | 2.40 (1.50–3.85) | 2.60 (1.60–4.22) | 3.08 (1.85–5.13) |
| Obese vs not, PA = 8 | 5.52 (2.29–13.3) | 6.58 (2.57–16.9) | 12.7 (4.57–35.2) |
| Years +10 | 1.34 (1.00–1.79) | 1.46 (1.08–1.98) | 1.63 (1.18–2.24) |
| Interaction LR p | 0.015 | 0.011 | < 0.001 |
| Nagelkerke R² | 0.10 | 0.14 | 0.19 |

### What it means
- **The conclusions are robust.** Direction, significance and the shape of the interaction are
  the same in every fit. The influential points make the effects **weaker**: they push every
  estimate towards the null, so they do not create the effects.
- **The "without top 5" fit is the principled sensitivity analysis.** Those 5 rows were already
  suspicious in Explore, before any model was fitted. Removing them changes the PA and years
  coefficients by about 30% and the interaction by 12%.
- **The "without 13" fit is shown only as an upper bound and is not adopted.** Removing all
  poorly fitted points always makes a model look better, so its larger ORs (for example 12.7)
  overstate the truth.
- **Two Assess concerns were artefacts.** Without the top 5 points, the years × PA interaction
  (p = 0.007 → 0.054 → 0.37) and the non-linearity in years working (Box–Tidwell p = 0.028 →
  0.13 → 0.22) are no longer significant. They were driven by the same few influential
  observations, not by real structure, so neither term is added to the model.

### Suggested remedial measures
1. **Check the source records** for ids 42, 57, 100, 179 and 189 (data entry, questionnaire
   wording, misclassified depression status). Correct them only if an error is confirmed.
   Never delete them only because they are influential.
2. **Report the full-data model as primary**, with the "without top 5" fit as a sensitivity
   analysis (done here).
3. **Use robust alternatives if concern remains:** bias-reduced (Firth) logistic regression,
   or robust (sandwich) standard errors. These keep all observations but limit how much any
   one can steer the result.
4. **Model years working flexibly** (a restricted cubic spline) in a larger sample to settle
   the borderline non-linearity.
5. **Recruit more obese participants at high activity levels.** Only 7 obese people score
   above 8, which is where the obesity OR is least precise.
6. **For a prediction purpose,** choose a cut-off from the ROC curve instead of 0.5, and
   validate in new data.

## 4.6 Assumption checks: summary

| Assumption | Verdict | Action |
|---|---|---|
| A1 binary outcome | Met | – |
| A2 independence | Met by design | – |
| A3 linearity in the logit | PA linear in both groups (GAM edf = 1.0). Years: borderline in the full data, not significant once influential points are removed | Kept linear. Spline suggested for future work |
| A4 multicollinearity | No problem (VIF ≤ 1.7 with centred PA). High uncentred VIF is structural | Centred PA reported for VIF; coefficients unchanged |
| A5 sample size | EPV ≈ 30, converged | – |
| A6 omitted terms | Quadratics and years × obesity not needed. Years × PA disappears without influential points | Not added |
| A7 influence | 5 influential but valid points; no \|DFBETAS\| > 1; conclusions unchanged without them | Sensitivity fit reported |

## 4.7 Model vs the known truth (simulated data only)

Because the data were simulated, the estimates can be compared with the true coefficients
(`present_estimates_vs_truth.png`):
- **Full data:** all true values lie inside the 95% CIs except the PA slope in non-obese
  people (true −0.40; estimate −0.23, CI −0.38 to −0.09). It is pulled towards zero by the
  planted points.
- **Without the top 5 points:** **all five** true values lie inside the 95% CIs.
- **Lesson:** a handful of unusual observations (5 out of 400, 1.25%) can noticeably weaken real
  effects. This is why the Assess step and the sensitivity fit matter.

## 4.8 Limitations

- **Cross-sectional design:** these are associations, not causes, and reverse causation is
  possible (depression may reduce activity).
- **Only three covariates:** residual confounding by age, sex, income, sleep or comorbidity
  is likely in real data.
- **Small subgroup:** the obese high-activity group is small, so the ORs at PA = 8 are imprecise.
- **Self-reported scores:** activity and depression would carry measurement error in practice.
- **Simulated data:** results illustrate the method and do not describe a real population.

## 4.9 Conclusion (answer to the research question)

Among working adults, higher physical activity was associated with lower odds of depression
only in non-obese people (OR 0.79 per point). In obese people there was no association
(OR 1.05). Obesity therefore modified the effect of physical activity (interaction p = 0.015),
and the excess odds of depression linked to obesity grew with activity level: from no
difference at low activity to more than a fivefold difference at high activity. Longer working
life showed a modest, borderline association with depression (OR 1.34 per 10 years). These
conclusions held when the influential observations were removed.
