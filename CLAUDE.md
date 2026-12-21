# CLAUDE.md — Logistic regression assignment (GDT500, Dataset 2)

## What this project is
GDT500 Multivariable Analysis continuous assessment, **logistic regression part only**
(brief: `CA STatistical Computation, Linear & Logisti.pdf`, Dataset 2).
Outcome `depression` (binary) regressed on `years_working`, `phys_activity`, `obesity`,
including a `phys_activity × obesity` interaction. Simulated data, n = 400, `set.seed(2026)`.

## Working rules
- **One step at a time.** Do only the step the user asks for (see `IMPLEMENTATION.md`).
  Do not run analysis ahead of the current step. Ask questions when the task is unclear.
- Follow the **RREAAAPP** framework, mapped onto the 6 modelling steps
  for multiple logistic regression. The mapping lives in `IMPLEMENTATION.md`.
- **Explore flags, it does not fix.** Suspicious values are listed, never removed or changed
  until the Assess / Present (sensitivity) steps.
- Never edit `data/raw/` by hand. Raw data is produced only by `scripts/01_generate_data.R`.
  Derived data goes to `data/processed/`.

## Code style
- R 4.6, tidyverse style, native pipe `|>`, 2-space indent, `snake_case`.
- Paths with `here::here()` (project root = `PracticalMLogRegression.Rproj`).
- Every script starts with a header block (purpose, inputs, outputs) and is commented.
- Models with `glm(..., family = binomial(link = "logit"))`, tidied with `broom`;
  tables with `gtsummary`; plots with `ggplot2`. (Same toolkit as the 2023 R practicals.)
- Report odds ratios as `exp(b)` with 95% CI.

## Coding of variables
| Variable | Values | Reference |
|---|---|---|
| depression | 0 = not depressed, 1 = depressed (outcome of interest) | 0 |
| obesity | 0 = not obese, 1 = obese | 0 = not obese |
| years_working | 0–40 years, continuous | – |
| phys_activity | 0–10 score, continuous | – |

## Layout
```
scripts/          numbered R scripts (01_generate_data.R, 02_..., ...)
data/raw/         depression_data.csv (generated, never edited)
data/processed/   cleaned / labelled data
outputs/figures/  saved plots
outputs/tables/   saved tables
docs/             step write-ups (01_reason, 02_assume, 03_results, 04_interpretation)
report.qmd        Quarto report at the root; runs scripts 02-06 via the `file:` chunk option
manifest.json     Posit Connect dependency file (regenerate after changing packages)
```

## Commands
```
Rscript scripts/01_generate_data.R      # regenerate raw data + range checks
quarto render report.qmd                # Quarto bundled with RStudio:
                                        # "C:/Program Files/RStudio/resources/app/bin/quarto/bin/quarto.exe"
# regenerate manifest (set QUARTO_PATH to the exe above first):
Rscript -e 'rsconnect::writeManifest(".", appPrimaryDoc = "report.qmd", quarto = TRUE)'
```
- Course PDFs are copyrighted: never commit them (`*.pdf` is git-ignored).
- Any package used only inside a script must be loaded with `library()` there, or the manifest misses it.

## Submission targets (Publish step)
- Public GitHub repo: https://github.com/SareepSP/logistic-regression-analysis-assignment (scripts, raw data, data docs). Named with a `logistic-` prefix (the brief says `regression-analysis-assignment`; the group chose this name).
- Rendered Quarto document on Posit Connect Cloud: https://01a296dc-57f7-91a0-b675-fc1aa3c109a8.share.connect.posit.cloud (public). Auto-republishes on every push to main. The admin page (owner login) is https://connect.posit.cloud/mohdsharifbinmohdali/content/01a296dc-57f7-91a0-b675-fc1aa3c109a8
