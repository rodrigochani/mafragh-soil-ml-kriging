# Mafragh soil data: machine learning versus ordinary kriging for clay content.
#
# Data: `mafragh` from the ade4 package (97 sites of the Mafragh plain, Annaba, Algeria).
# Target: clay fraction. Predictors for the ML models: the other soil variables and the
# elevation class. Silt and sand are excluded because clay + silt + sand = 1, so including
# them would leak the target.
#
# Evaluation: the same 10-fold cross-validation folds for every model, so the metrics are
# out-of-sample and comparable. Run from the repository root:
#   Rscript scripts/mafragh_workflow.R

suppressPackageStartupMessages({
  library(ade4)
  library(sp)
  library(gstat)
  library(randomForest)
  library(e1071)
  library(gbm)
})
has_xgb <- requireNamespace("xgboost", quietly = TRUE)

set.seed(42)
dir.create("outputs", showWarnings = FALSE)

# ---------------------------------------------------------------- data
data(mafragh, package = "ade4")
env <- mafragh$env
names(env) <- c("clay", "silt", "sand", "k2o", "mg", "na_100g", "k",
                "conductivity", "retention", "na_l", "elevation")
d <- cbind(mafragh$xy, env)   # x, y: site coordinates in the units of the ade4 map

predictors <- c("k2o", "mg", "na_100g", "k", "conductivity", "retention", "na_l", "elevation")
form <- as.formula(paste("clay ~", paste(predictors, collapse = " + ")))

k <- 10
folds <- sample(rep(seq_len(k), length.out = nrow(d)))

# ---------------------------------------------------------------- models
fit_predict <- list(
  RF = function(tr, te) predict(randomForest(form, data = tr, ntree = 500), te),
  SVM = function(tr, te) predict(svm(form, data = tr), te),
  GBM = function(tr, te) {
    m <- gbm(form, data = tr, distribution = "gaussian", n.trees = 500,
             interaction.depth = 2, shrinkage = 0.05, bag.fraction = 0.8,
             n.minobsinnode = 5, verbose = FALSE)
    predict(m, te, n.trees = 500)
  }
)
if (has_xgb) {
  fit_predict$XGB <- function(tr, te) {
    m <- xgboost::xgboost(data = as.matrix(tr[, predictors]), label = tr$clay,
                          nrounds = 200, max_depth = 3, eta = 0.05,
                          objective = "reg:squarederror", verbose = 0)
    predict(m, as.matrix(te[, predictors]))
  }
} else {
  message("Package 'xgboost' not installed: skipping the XGB model.")
}

cv_pred <- sapply(fit_predict, function(f) {
  p <- numeric(nrow(d))
  for (i in seq_len(k)) {
    te <- folds == i
    p[te] <- f(d[!te, ], d[te, ])
  }
  p
})

# ---------------------------------------------------------------- ordinary kriging
pts <- d
coordinates(pts) <- ~ x + y
v_emp <- variogram(clay ~ 1, pts)
v_fit <- fit.variogram(v_emp, vgm(c("Sph", "Exp", "Gau")))
ok_cv <- krige.cv(clay ~ 1, pts, model = v_fit, nfold = folds, verbose = FALSE)
cv_pred <- cbind(cv_pred, OK = ok_cv$var1.pred)

# ---------------------------------------------------------------- metrics
metrics <- data.frame(
  model = colnames(cv_pred),
  RMSE = apply(cv_pred, 2, function(p) sqrt(mean((p - d$clay)^2))),
  MAE  = apply(cv_pred, 2, function(p) mean(abs(p - d$clay))),
  R2   = apply(cv_pred, 2, function(p) 1 - sum((d$clay - p)^2) / sum((d$clay - mean(d$clay))^2)),
  row.names = NULL
)
metrics[, -1] <- round(metrics[, -1], 4)
write.csv(metrics, "outputs/cv_metrics.csv", row.names = FALSE)
write.csv(cbind(d[, c("x", "y", "clay")], round(cv_pred, 4)),
          "outputs/cv_predictions.csv", row.names = FALSE)
print(v_fit)
print(metrics)

# ---------------------------------------------------------------- kriging map
# Prediction grid inside the outline of the study area shipped with ade4.
grid <- spsample(mafragh$Spatial.contour, type = "regular", n = 6000)
gridded(grid) <- TRUE
ok_map <- krige(clay ~ 1, pts, grid, model = v_fit, debug.level = 0)

# Map with a colour bar on the right of each panel.
map_panel <- function(sgdf, col, pal, title) {
  z <- sgdf[[col]]
  zl <- range(z, na.rm = TRUE)
  image(sgdf[col], col = pal, zlim = zl)
  title(title)
  plot(mafragh$Spatial.contour, add = TRUE)
  points(pts, pch = 20, cex = 0.5)
  usr <- par("usr")
  xl <- usr[2] + 0.03 * diff(usr[1:2]); xr <- xl + 0.04 * diff(usr[1:2])
  yb <- seq(usr[3], usr[4], length.out = length(pal) + 1)
  rect(xl, head(yb, -1), xr, yb[-1], col = pal, border = NA, xpd = NA)
  ticks <- pretty(zl, 4); ticks <- ticks[ticks >= zl[1] & ticks <= zl[2]]
  ty <- usr[3] + (ticks - zl[1]) / diff(zl) * diff(usr[3:4])
  text(xr, ty, format(ticks), pos = 4, cex = 0.7, xpd = NA)
}
png("outputs/kriging_clay.png", width = 1800, height = 650, res = 150)
op <- par(mfrow = c(1, 2), mar = c(0.5, 0.5, 2.5, 5))
map_panel(ok_map, "var1.pred", hcl.colors(50, "YlOrBr", rev = TRUE), "Ordinary kriging: clay fraction")
map_panel(ok_map, "var1.var", hcl.colors(50, "Blues 3", rev = TRUE), "Kriging variance")
par(op)
invisible(dev.off())

png("outputs/variogram_clay.png", width = 900, height = 700, res = 150)
print(plot(v_emp, v_fit, main = "Clay: empirical and fitted variogram"))
invisible(dev.off())

message("Done. Results written to outputs/.")
