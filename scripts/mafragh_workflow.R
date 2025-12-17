
# Load required libraries
library(tmap)
library(randomForest)
library(e1071)
library(gbm)
library(xgboost)
library(sp)
library(gstat)
library(ggplot2)
library(dplyr)
library(tidyr)
library(readr)

# Load data
data <- read.csv('data/raw/mafragh_geoloc_en.tsv', sep = '	')

# Model training and prediction functions
train_rf <- function(data) {
  rf_model <- randomForest(Clay ~ ., data = data)
  return(rf_model)
}

train_svm <- function(data) {
  svm_model <- svm(Clay ~ ., data = data)
  return(svm_model)
}

train_gbm <- function(data) {
  gbm_model <- gbm(Clay ~ ., data = data, distribution = 'gaussian')
  return(gbm_model)
}

train_xgb <- function(data) {
  xgb_model <- xgboost(data = as.matrix(data[, -1]), label = data$Clay, nrounds = 100)
  return(xgb_model)
}

# Kriging model function
kriging_model <- function(data) {
  coordinates(data) <- ~x + y
  vgm_model <- variogram(Clay ~ 1, data = data)
  krige_model <- krige(Clay ~ 1, data, data, model = vgm_model)
  return(krige_model)
}

# Train models
rf_model <- train_rf(data)
svm_model <- train_svm(data)
gbm_model <- train_gbm(data)
xgb_model <- train_xgb(data)

# Kriging model
krige_model <- kriging_model(data)

# Predict using trained models
rf_predictions <- predict(rf_model, data)
svm_predictions <- predict(svm_model, data)
gbm_predictions <- predict(gbm_model, data)
xgb_predictions <- predict(xgb_model, data)

# Kriging predictions
krige_predictions <- krige_model$var1.pred

# Save model performance metrics
rmse <- function(predicted, observed) {
  sqrt(mean((predicted - observed)^2))
}

model_metrics <- data.frame(
  Model = c('RF', 'SVM', 'GBM', 'XGB', 'Kriging'),
  RMSE = c(rmse(rf_predictions, data$Clay),
           rmse(svm_predictions, data$Clay),
           rmse(gbm_predictions, data$Clay),
           rmse(xgb_predictions, data$Clay),
           rmse(krige_predictions, data$Clay))
)

# Save metrics to CSV
write.csv(model_metrics, 'outputs/ml_rmse.csv')

# Visualize models on map
# RF Model Map
rf_map <- tm_shape(data) + 
  tm_borders() + 
  tm_fill(col = 'Clay', palette = 'Blues', style = 'cont', title = 'RF Model')

# SVM Model Map
svm_map <- tm_shape(data) + 
  tm_borders() + 
  tm_fill(col = 'Clay', palette = 'Blues', style = 'cont', title = 'SVM Model')

# GBM Model Map
gbm_map <- tm_shape(data) + 
  tm_borders() + 
  tm_fill(col = 'Clay', palette = 'Blues', style = 'cont', title = 'GBM Model')

# XGB Model Map
xgb_map <- tm_shape(data) + 
  tm_borders() + 
  tm_fill(col = 'Clay', palette = 'Blues', style = 'cont', title = 'XGB Model')

# Kriging Model Map
kriging_map <- tm_shape(data) + 
  tm_borders() + 
  tm_fill(col = 'Clay', palette = 'Blues', style = 'cont', title = 'Kriging Model')

# Save HTML maps
tmap_save(rf_map, 'outputs/maps/rf_model_map.html')
tmap_save(svm_map, 'outputs/maps/svm_model_map.html')
tmap_save(gbm_map, 'outputs/maps/gbm_model_map.html')
tmap_save(xgb_map, 'outputs/maps/xgb_model_map.html')
tmap_save(kriging_map, 'outputs/maps/kriging_model_map.html')

# Print model metrics to console
print(model_metrics)

