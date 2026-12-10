# Shared helper functions used by every model file (01-08).
# Each model file runs source("helpers.R") so it can still be knit on its own.

library(caret)

# Financial assumptions from the presentation, shared by 10_FINANCIALS.Rmd and
# the report's introduction. Change them here and both update.
cost_per_song   <- 25000     # cost to push (promote) one song
revenue_per_hit <- 3000000   # revenue earned by one hit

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

# Plain-language numbers about a final model's test-set confusion matrix,
# used in each model's "Interpreting the final model" section
interp_stats <- function(cm) {
  tb <- cm$table                                   # rows = predicted, columns = actual
  list(kappa   = round(unname(cm$overall["Kappa"]), 3),
       caught  = tb["1", "1"], hits = sum(tb[, "1"]), flagged = sum(tb["1", ]),
       sens    = tb["1", "1"] / sum(tb[, "1"]),     # share of real hits caught
       prec    = tb["1", "1"] / sum(tb["1", ]),     # share of flagged songs that are hits
       base    = sum(tb[, "1"]) / sum(tb))          # share of all songs that are hits
}
pct <- function(x) paste0(round(100 * x), "%")

# Labelled confusion matrix plus one line of interpretation in context.
# Use in a chunk with results = 'asis'.
cm_explain <- function(cm) {
  tb <- cm$table                                   # rows = predicted, columns = actual
  tp <- tb["1", "1"]; fp <- tb["1", "0"]; fn <- tb["0", "1"]; tn <- tb["0", "0"]
  acc  <- (tp + tn) / sum(tb)
  none <- (fp + tn) / sum(tb)                      # accuracy of calling no song a hit
  cat("|  | Actually a hit | Actually not a hit |\n|---|---|---|\n",
      "| **Predicted hit** | TP = ", tp, " (hits caught) | FP = ", fp, " (false alarms) |\n",
      "| **Predicted not a hit** | FN = ", fn, " (missed hits) | TN = ", tn, " (correctly passed over) |\n\n",
      "Accuracy is ", pct(acc), ", ", if (acc < none) "below" else "above",
      " the ", pct(none), " from calling no song a hit, but Kappa (", round(unname(cm$overall["Kappa"]), 3),
      ") shows ", if (unname(cm$overall["Kappa"]) >= 0.15) "real" else "only modest", " skill: ", pct(tp / (tp + fp)), " of flagged songs are hits, against ",
      pct((tp + fn) / sum(tb)), " of all songs. It catches ", pct(tp / (tp + fn)),
      " of the real hits (sensitivity) but misses ", fn, ", and correctly passes over ",
      pct(tn / (tn + fp)), " of non-hits (specificity) while raising ", fp, " false alarms.\n", sep = "")
}

# Pick the cutoff for a stage from its cross-validated probabilities and
# report both the cutoff and the CV kappa it gives
tune_stage <- function(cv_prob, actual) {
  tab <- cutoff_table(cv_prob, actual)
  list(cutoff = tab$cutoff[which.max(tab$kappa)], cv_kappa = max(tab$kappa))
}
