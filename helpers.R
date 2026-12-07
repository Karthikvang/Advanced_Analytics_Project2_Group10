# Shared helper functions used by every model file (01-08).
# Each model file runs source("helpers.R") so it can still be knit on its own.

library(caret)

# Where the rds files live
rds_path <- function(name) {
  dir <- "rds"
  dir.create(dir, showWarnings = FALSE)
  file.path(dir, paste0(name, ".rds"))
}

# Turn hit probabilities into 0/1 predictions
to_bin <- function(prob, cutoff = 0.5) {
  factor(ifelse(prob >= cutoff, "1", "0"), levels = c("0", "1"))
}

# Confusion matrix for a vector of hit probabilities ("1" = hit is the positive class)
cm_of <- function(prob, actual, cutoff = 0.5) {
  confusionMatrix(to_bin(prob, cutoff), factor(actual, levels = c("0", "1")), positive = "1")
}

# Kappa for a vector of hit probabilities
kappa_of <- function(prob, actual, cutoff = 0.5) {
  unname(cm_of(prob, actual, cutoff)$overall["Kappa"])
}

# Kappa at every cutoff. Used to pick the best cutoff from TRAINING-data
# (cross-validated or out-of-bag) probabilities, never from the test data.
cutoff_table <- function(prob, actual, cutoffs = seq(0.05, 0.8, by = 0.025)) {
  data.frame(cutoff = cutoffs,
             kappa  = sapply(cutoffs, function(t) kappa_of(prob, actual, t)))
}

best_cutoff <- function(prob, actual, cutoffs = seq(0.05, 0.8, by = 0.025)) {
  tab <- cutoff_table(prob, actual, cutoffs)
  tab$cutoff[which.max(tab$kappa)]
}

# One row of test-set metrics per model stage
get_metrics <- function(cm) {
  c(accuracy    = unname(cm$overall["Accuracy"]),
    kappa       = unname(cm$overall["Kappa"]),
    sensitivity = unname(cm$byClass["Sensitivity"]),
    specificity = unname(cm$byClass["Specificity"]),
    precision   = unname(cm$byClass["Pos Pred Value"]))
}

# Table comparing every stage of a model:
#   stage_table(list("Stage 0: ..." = cm0, ...), cv_kappa = c(k0, ...))
# cv_kappa is the kappa on the TRAINING data (cross-validated / out-of-bag)
# that each stage was chosen on; the other columns are test-set results.
stage_table <- function(cms, cv_kappa = NULL) {
  tab <- do.call(rbind, lapply(cms, get_metrics))
  if (!is.null(cv_kappa)) tab <- cbind(train_cv_kappa = cv_kappa, tab)
  knitr::kable(round(tab, 4), caption = "Every stage: kappa it was chosen on (training CV), then test-set results")
}

# Pick the cutoff for a stage from its cross-validated probabilities and
# report both the cutoff and the CV kappa it gives
tune_stage <- function(cv_prob, actual) {
  tab <- cutoff_table(cv_prob, actual)
  list(cutoff = tab$cutoff[which.max(tab$kappa)], cv_kappa = max(tab$kappa))
}
