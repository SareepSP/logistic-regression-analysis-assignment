# Step 1 — Reason

RREAAAPP step: **Reason**. Sources: the assignment brief (Dataset 2) and the structure
of `data/raw/depression_data.csv`. No data have been analysed for this step.

## 1. What the brief asks

- Binary outcome **depression** ("depressed" / "not depressed").
- Covariates **years_working** (0–40), **phys_activity** (0–10) and **obesity** ("obese" / "not obese").
- Two models are required:
  - Model 1: `depression ~ years_working + phys_activity + obesity`
  - Model 2: Model 1 `+ phys_activity:obesity`
- The brief points to one question: whether the link between physical activity and depression
  **depends on obesity** (effect modification).

## 2. Structure of the dataset

| Item | Description |
|---|---|
| Design | Cross-sectional: one row per person, all variables measured at the same time |
| Unit of analysis | An individual working adult |
| n | 400 (no repeated measures, no clustering) |
| Missing data | None expected (checked again in the Read step) |

| Variable | Type | Coding | Role in the analysis |
|---|---|---|---|
| `depression` | binary | 0 = not depressed, **1 = depressed** | **Outcome** (the event modelled) |
| `phys_activity` | continuous, 0–10 | higher score = more active | **Main exposure** |
| `obesity` | binary | **0 = not obese (ref)**, 1 = obese | Exposure and **possible effect modifier** of `phys_activity` |
| `years_working` | continuous, 0–40 years | – | **Covariate / possible confounder** (work-related stress and age-related decline in activity) |
| `id` | integer | 1–400 | identifier only, not modelled |

Because the outcome is binary (0/1), **binary logistic regression** is the method to use,
with results reported as odds ratios (OR = exp(b)).

Assumed relationships, used to decide each variable's role:

```
years_working ──────────────┐
      │                     ▼
      └──► phys_activity ──► depression
                ▲           ▲
obesity ────────┴───────────┘
   (obesity may also change the strength of phys_activity → depression)
```

## 3. Research question

> Among working adults, is physical activity associated with depression, and does this
> association differ between obese and non-obese individuals, after adjusting for years of working?

## 4. Objectives

**General objective**
To determine the factors associated with depression among working adults, and whether
obesity modifies the association between physical activity and depression.

**Specific objectives**
1. To describe the participants by depression status: years of working, physical activity
   score and obesity.
2. To find the unadjusted (crude) association of each factor with depression
   (simple logistic regression, Modelling Step 1).
3. To estimate the adjusted odds ratios of years of working, physical activity and obesity
   for depression (multiple logistic regression, Model 1).
4. To find out whether the association between physical activity and depression differs by
   obesity status (interaction term, Model 2), and to compare Model 1 with Model 2.
5. To assess the final model: its assumptions, goodness of fit, and any outliers or
   influential observations. Includes a sensitivity analysis without the influential points.

## 5. Hypotheses

All tests are two-sided, α = 0.05. Hypotheses are stated as a researcher would state them before
seeing the data, so the known simulation truth is not used here.

| # | Null hypothesis (H₀) | Alternative hypothesis (H₁) | Test |
|---|---|---|---|
| H1 | Years of working is not associated with depression (OR = 1), adjusting for PA and obesity | Years of working is associated with depression (OR ≠ 1). Expected direction: OR > 1 | Wald test, Model 1 |
| H2 | Physical activity is not associated with depression (OR = 1), adjusting for the others | Physical activity is associated with depression (OR ≠ 1). Expected direction: OR < 1 (inverse association) | Wald test, Model 1 |
| H3 | Obesity is not associated with depression (OR = 1), adjusting for the others | Obese people have different odds of depression (OR ≠ 1). Expected direction: OR > 1 | Wald test, Model 1 |
| H4 | The association between PA and depression is the same in obese and non-obese people (interaction β = 0) | The association differs by obesity status (β ≠ 0) | Wald test of `phys_activity:obesity`, and likelihood-ratio test of Model 2 vs Model 1 |

How the result of H4 changes the reporting:
- If H4 is **rejected**, Model 2 is the preliminary final model, and the PA and obesity effects
  are reported **separately for each obesity group / at chosen PA values**. A single OR for
  PA or for obesity would be misleading.
- If H4 is **not rejected**, the more parsimonious Model 1 is kept and H1–H3 are interpreted from it.

## 6. How this sets up the next steps

| Next step | What carries forward from Reason |
|---|---|
| Read | Coding and reference levels in Section 2 (depression = 1 is the event, not obese = reference) |
| Explore | Compare variables by depression status (Objective 1). Check the PA distribution in each obesity group, because the interaction needs enough spread of PA in both groups. |
| Assume | Binary outcome ✓, independent observations (one row per person, no clustering) ✓. Still to check: linearity in the logit, multicollinearity, influence. |
| Apply | Simple logistic regression → Model 1 → Model 2 (H1–H4) |
| Assess / Present | Objective 5 and the sensitivity fit |

## 7. Limitations recognised at the planning stage

- **Cross-sectional data**: these are associations, not causes. For example, depression may
  lower physical activity (reverse causation).
- **Few covariates**: age, sex, income, sleep and chronic illness are not measured, so
  residual confounding is possible.
- **Simulated data**: the findings illustrate the method and describe no real population.
- **Obese group ≈ 30% (~115 people)**: interaction estimates will be less precise than
  the main effects.
