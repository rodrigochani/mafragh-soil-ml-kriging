# Mafragh Soil: Machine Learning vs. Ordinary Kriging

Predicting the **clay fraction** of 97 soil sites on the Mafragh coastal plain (Annaba, Algeria) in two ways:

- **Machine learning** from the other soil variables: Random Forest, SVM and GBM (plus XGBoost if the package is installed).
- **Ordinary kriging** from the site coordinates alone, with a fitted variogram (gstat).

All models are compared with the **same 10-fold cross-validation folds**, so every metric is out-of-sample.

![Ordinary kriging of the clay fraction and kriging variance](docs/figures/kriging_clay.png)

## Results

Cross-validated metrics produced by `scripts/mafragh_workflow.R` (seed 42, without XGBoost):

| Model | RMSE | MAE | R² |
|---|---|---|---|
| Random Forest | 0.115 | 0.091 | 0.41 |
| SVM (radial) | 0.119 | 0.090 | 0.38 |
| GBM | 0.136 | 0.107 | 0.18 |
| Ordinary kriging | 0.118 | 0.087 | 0.38 |

With 97 sites, the differences between RF, SVM and kriging are small and could change with other folds. GBM with these settings performs worse.

## Data

The script loads the `mafragh` dataset from the R package **ade4**, so no data file is stored in this repository.

- `x`, `y`: site coordinates, in the units of the map distributed with ade4.
- Soil variables: clay, silt and sand fractions, K₂O, Mg²⁺, Na⁺ (per 100 g), K⁺, conductivity, retention, Na⁺ (per litre), and an elevation class.

Silt and sand are not used as predictors, because clay + silt + sand = 1 and they would give the target away.

## Quick start (R)

```r
install.packages(c("ade4", "sp", "gstat", "randomForest", "e1071", "gbm"))
# optional: install.packages("xgboost")
```

From the repository root:

```bash
Rscript scripts/mafragh_workflow.R
```

Outputs in `outputs/`:
- `cv_metrics.csv`: RMSE, MAE and R² for each model.
- `cv_predictions.csv`: cross-validated predictions for each site.
- `kriging_clay.png` and `variogram_clay.png`: kriging map, kriging variance and variogram fit.

## Data credits and references

The data come from de Bélair & Bencheikh-Lehocine (1987), as distributed in the ade4 package (GPL ≥ 2). A description of the dataset in French is available at http://pbil.univ-lyon1.fr/R/pdf/pps053.pdf (Chessel & Lobry).

- de Bélair, G., & Bencheikh-Lehocine, M. (1987). Composition et déterminisme de la végétation d'une plaine côtière marécageuse : La Mafragh (Annaba, Algérie). *Bulletin d'Écologie*, 18(4), 393–407.
- Pavoine, S., Vela, E., Gachet, S., de Bélair, G., & Bonsall, M. B. (2011). Linking patterns in phylogeny, traits, abiotic variables and space: a novel approach to linking environmental filtering and plant community assembly. *Journal of Ecology*, 99, 165–175. https://doi.org/10.1111/j.1365-2745.2010.01743.x
- Dray, S., & Dufour, A.-B. (2007). The ade4 package: implementing the duality diagram for ecologists. *Journal of Statistical Software*, 22(4), 1–20. https://doi.org/10.18637/jss.v022.i04
- Pebesma, E. J. (2004). Multivariable geostatistics in S: the gstat package. *Computers & Geosciences*, 30(7), 683–691. https://doi.org/10.1016/j.cageo.2004.03.012
- Breiman, L. (2001). Random forests. *Machine Learning*, 45, 5–32. https://doi.org/10.1023/A:1010933404324
- Friedman, J. H. (2001). Greedy function approximation: a gradient boosting machine. *The Annals of Statistics*, 29(5), 1189–1232. https://doi.org/10.1214/aos/1013203451

## License

The code in this repository is released under the MIT License (see `LICENSE`). The dataset is not redistributed here and remains subject to the ade4 licence and to its original authors.
