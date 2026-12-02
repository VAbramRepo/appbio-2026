#!/usr/bin/env Rscript

# List true and false positive genes from a classification file.

# Input file produced by evaluate_edger.r.
CLASSIFICATION_FILE = "edger_classifications.csv"

# Optional CSV output file for the positive gene list.
OUTPUT_FILE = ""

# Allow the classification input and positive-list output to be set by caller.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) %% 2 != 0) {
  stop("Usage: Rscript src/list_positives.r [--input FILE] [--output FILE]")
}
if (length(args) > 0) {
  for (i in seq(1, length(args), by = 2)) {
    option <- args[[i]]
    value <- args[[i + 1]]
    if (option == "--input") {
      CLASSIFICATION_FILE <- value
    } else if (option == "--output") {
      OUTPUT_FILE <- value
    } else {
      stop("Unknown option: ", option,
           "\nUsage: Rscript src/list_positives.r [--input FILE] [--output FILE]")
    }
  }
}

# Load and validate the per-gene classifications.
cat("# Loading classifications from:", CLASSIFICATION_FILE, "\n")
results <- read.csv(CLASSIFICATION_FILE, check.names = FALSE, stringsAsFactors = FALSE)
if (!all(c("id", "FDR", "classification") %in% names(results))) {
  stop("Classification file must have id, FDR, and classification columns")
}
if (anyNA(results$id) || anyNA(results$FDR) || anyNA(results$classification)) {
  stop("Classification file cannot contain missing ids, FDR values, or classifications")
}

# Select true and false positives and report their counts.
categories <- c(TP = "true_positive", FP = "false_positive")
selected <- results[results$classification %in% categories, c("id", "FDR", "classification"), drop = FALSE]
for (label in names(categories)) {
  entry <- categories[[label]]
  cat("#", label, ":", sum(results$classification == entry), "genes\n")
}

# Save a combined CSV when requested; otherwise print each category to stdout.
if (nzchar(OUTPUT_FILE)) {
  cat("# Saving positive gene list to:", OUTPUT_FILE, "\n")
  write.csv(selected, OUTPUT_FILE, row.names = FALSE, quote = FALSE)
} else {
  for (label in names(categories)) {
    entry <- categories[[label]]
    category_results <- selected[selected$classification == entry, c("id", "FDR"), drop = FALSE]
    cat("#", label, "genes\n")
    if (nrow(category_results)) {
      write.table(category_results, row.names = FALSE, col.names = TRUE, sep = "\t", quote = FALSE)
    }
  }
}
