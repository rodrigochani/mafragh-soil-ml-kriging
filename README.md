# Mafragh Soil ML + Kriging (English version)

This repository contains a fully English, reproducible workflow for:
- **Predictive modeling** on the Mafragh soil point dataset (caret: Random Forest, SVM, GBM, XGBoost).
- **Spatial interpolation** of the target variable using **ordinary kriging** (gstat).
- Optional **spatial block cross‑validation** (blockCV) for a more realistic assessment when spatial autocorrelation exists.

## Data

The dataset is included as a tab-separated file:

- `data/raw/mafragh_geoloc_en.tsv`

Column dictionary:
- `easting`, `northing`: projected coordinates (units depend on the original dataset CRS)
- `clay`, `silt`, `sand`: texture fractions
- `k2o`, `mg`, `na_per_100g`, `k`, `conductivity`, `retention`, `na_per_l`: soil chemical/physical variables (names reflect the original columns)
- `elevation_class`: categorical elevation class from the original dataset

## Quick start (R)

1) Open the RStudio project (`Mafragh_Soil_ML_Kriging.Rproj`) or work from the repo root.

2) Install packages (example):
```r
install.packages(c("caret","dplyr","ggplot2","sf","blockCV","tmap","doParallel","gstat","ranger","corrplot","xgboost","kernlab"))
```

3) Run the main script:
```r
source("scripts/mafragh_workflow.R")
```

Outputs will be created under `outputs/` (metrics tables + optional HTML maps).

## Notes

- Kriging maps require only coordinates + target variable, so they work out of the box.
- ML **mapping** across a grid is only meaningful if you have wall‑to‑wall predictor layers. This repo therefore provides:
  - ML evaluation at point level (default), and
  - coordinate‑augmented ML as an *optional* exploratory mapper (clearly labeled as such).

## Reference

The original paper provided by you is included at `docs/reference/reference_paper.pdf`.
