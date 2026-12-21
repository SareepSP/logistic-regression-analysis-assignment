# Step 2c — Assume

RREAAAPP step: **Assume**. This step states, before any model is fitted, what binary
logistic regression requires. Each assumption is checked later in the Assess step
(`scripts/05_assess.R`).

## Distributional assumption

For person *i*, the outcome is a Bernoulli (binomial with 1 trial) random variable:

  Y_i | x_i ~ Bernoulli(π_i),   Y_i = 1 if depressed, 0 if not

and the probability is linked to the covariates through the **logit link**:

  logit(π_i) = ln[π_i / (1 − π_i)] = β0 + β1·years_working + β2·phys_activity + β3·obese
               (+ β4·phys_activity × obese in Model 2)

Consequences for how the model is checked:
- The variance is set by the mean, Var(Y_i) = π_i(1 − π_i). There is **no** normality or
  constant-variance assumption on the residuals, unlike linear regression.
- Estimation uses maximum likelihood, so the Wald and likelihood-ratio tests rely on
  large-sample (asymptotic) theory.

## Assumptions to verify

| # | Assumption | Why it matters | How it is checked (Assess) | Status before modelling |
|---|---|---|---|---|
| A1 | **Binary outcome** with the event coded 1 | The model gives P(Y = 1) | Read step: levels `not depressed` / `depressed` | ✅ met by design |
| A2 | **Independence** of observations | Standard errors assume independent people | Design check: one row per person, no clustering, repeated measures or matching | ✅ met by design (cross-sectional, unique ids) |
| A3 | **Linearity in the logit** for continuous covariates | A curved relationship would give biased ORs | Box–Tidwell terms (x·ln x), empirical logit plots by deciles, GAM smooths | ⏳ Assess |
| A4 | **No (severe) multicollinearity** | Inflated SEs, unstable estimates | Correlation matrix (Explore: \|r\| ≤ 0.25), VIF, correlation of estimates, SE sizes | ⏳ Assess. Explore found weak correlations only |
| A5 | **Adequate sample size** and no complete separation | MLE can be biased or fail to converge | Events per variable (119 events / 4 parameters ≈ 30, rule of thumb ≥ 10); convergence; no huge SEs | ⏳ Apply / Assess |
| A6 | **Correct model form**: no important omitted term or interaction | Missing terms bias the coefficients | LR tests of added quadratic and other interaction terms; binned residuals vs covariates; Hosmer–Lemeshow; calibration | ⏳ Assess |
| A7 | **No unduly influential observations** | One or a few points can drive the result | Standardised residuals, leverage (hat), Cook's distance, DFBETAS. The sensitivity fit comes in the Present step | ⏳ Assess. 9 rows flagged in Explore |

Not required: normally distributed covariates or residuals, equal variances, or a linear
relationship between Y itself and X.
