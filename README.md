# Auto Insurance Pricing Model: Frequency-Severity Pure Premium

We build a pure premium model from public French motor third-party liability data (freMTPL2). The project follows a pricing workflow. We clean the data in SQL, explore and model it in R, validate on held-out data, and deliver rating tables with a premium calculator in Excel.

Tools used are SQL (SQLite), R, Excel, LaTeX and Git. The model is a Poisson GLM for claim frequency with a flat severity per reported claim.

## Business Question

We want the expected claim cost of an auto policy and the rating characteristics that drive it. Pure premium is expected loss cost only. It excludes expenses, profit, taxes, reinsurance and investment income.

## Data

The source is freMTPL2, which has a policy and exposure table and a claim amount table. We downloaded both as ARFF files from OpenML and converted them to CSV in R.

After cleaning, the modeling table has 678,013 policies, about 358,000 policy-years of exposure and 36,056 reported claims. Only about 26,600 of these claims have a recorded amount.

The SQL cleaning caps exposure at one year and claim counts at four per policy. It joins claim amounts to policies and never alters the raw tables. Each decision is recorded in `docs/data_decisions.md`.

We split the policies at random, 80% for training and 20% for testing, with seed 2026. The training set has about 542,000 policies and the test set has about 136,000. We selected variables on the training data and used the test set to confirm the choices. A few refinements were prompted by test-set checks, and we list them under Process Notes.

## Method

We first computed exposure-weighted claim frequency for every rating variable and chose bands from the data.

The frequency model is a Poisson GLM with a log link. Its rating variables are driver age (9 bands), vehicle age (6 bands), bonus-malus (5 bands), vehicle power (9 levels), fuel type, region (22 levels) and log density. We tested vehicle area and brand and dropped both.

Claim rates per year are much higher on short policies, especially for new vehicles. We keep the usual log-exposure offset and add a log-exposure term, plus a separate term for new vehicles. This lowered AIC by about 5,900 and was the largest single improvement. We kept all short policies, because policy length may depend on whether a claim occurred.

New vehicles with bonus-malus above 100 were over-predicted by more than a factor of two on the training data. One interaction term, with a multiplier of about 0.39, corrected this.

For severity, we fit gamma GLMs to claims capped at 35,000, the 99.5th percentile. None beat a flat average on held-out data, so every policy uses the same severity per reported claim.

The premium is the annual frequency at one full year multiplied by the flat severity at a per-claim limit. The base limit is 250,000.

## Results

All results below come from the held-out test set.

| Measure | Result |
|---|---|
| Deviance per policy, final model | 0.3036 |
| Flat-frequency baseline | 0.3313 (final model 8.4% lower) |
| Exposure-only baseline | 0.3154 (final model 3.7% lower) |
| Exposure-weighted Gini coefficient | 0.264 |
| Actual frequency, top and bottom predicted decile | 25.2% and 5.1%, about 4.9 to 1 |
| Claims, actual and predicted | 7,224 and 7,241 |

In every decile, actual claims are within about 8% of predicted claims.

Mean full-year pure premium by per-claim limit:

| Limit | Severity per reported claim | Pure premium |
|---|---|---|
| 100,000 | 1,375.6 | 106.34 |
| 250,000 (base) | 1,493.9 | 115.48 |
| 1,000,000 | 1,606.4 | 124.18 |
| No limit | 1,737.5 | 134.31 |

The calibration and ranking charts are in `report/figures/`. The full write-up is in `report/`.

## Excel Deliverable

`excel/auto_pricing_calculator.xlsx` contains a premium calculator with dropdowns and input checks, the rating tables with confidence intervals, the model parameters and severity options, and a Verification sheet. The workbook matches the R predictions exactly on a 12-policy sample. The sample covers band edges, new vehicles, the bonus-malus corner, the vehicle power cap and density extremes.

## Limitations

Annual claim rates are higher on short policies, and the data cannot show why. A full-year premium therefore understates loss cost per exposure-year for a book with many short policies. The mean full-year premium is 115.48, while the predicted loss per exposure-year is 150.22.

No rating variable improved severity predictions out of sample. All three claims above 1,000,000 came from drivers aged 18 to 20. Our estimate is that flat severity understates cost for young drivers at higher limits. This rests on three claims and is not established.

The 250,000 base case rests on 12 training claims above that limit. The unlimited figure depends heavily on three claims above 1,000,000, one of which is 4.08 million.

About 27% of reported claims have no recorded amount. We treat them as zero cost. The data cannot confirm this. Our reason is that severity per recorded claim overstated test losses by about 50%.

Predicted test losses were 10.2% above actual. The test set had no claims above 250,000, where we expected about three. We believe the gap comes from the tail, since claim frequency was within 0.3% of actual.

Bonus-malus above 100 is one band, so values of 106 and 190 receive the same price. In the top 1% of predicted risk, actual claims were about 11% below predicted, which may be over-prediction or noise. We have not tested which.

The data cover one country and one period. The model has no trend, inflation, expenses, profit or reinsurance, and it should not be used outside the ranges in the data.

## Process Notes

A coarse banding of vehicle power removed real signal. The `add1` diagnostic identified this, and we restored the original factor.

We found the new-vehicle corner by reviewing the highest premiums on the test set. The case for the fix rests on the training data, where the over-prediction was larger. The test figures are therefore slightly optimistic.

The first version of the pure premium used severity per recorded claim. A calibration check against actual losses showed the overstatement, so we switched to severity per reported claim.

## Reproducing

The repository does not store the raw data or the generated files. The `.rds` models and the SQLite database are produced by the scripts.

First, download freMTPL2freq and freMTPL2sev as ARFF files from OpenML into `data/raw/`. Next, open the project in RStudio so that the working directory is the project root. All script paths are relative to that folder.

Then run the scripts in `R/` in numeric order, starting with `00_convert_data.R`. The script `01_build_database.R` builds the SQLite database and runs the two SQL files in `sql/`. The random seed is 2026.

## Repository Layout

```
sql/      data quality checks and modeling table
R/        conversion, exploration, frequency model, severity model, validation, export
excel/    rating tables and premium calculator
report/   LaTeX report and figures
docs/     data decisions
```
