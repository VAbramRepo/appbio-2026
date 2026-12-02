#!/usr/bin/env Rscript

# Classify differential expression results against simulated ground truth.

# Simulated counts file containing gene ids and their true status.
COUNTS_FILE = "simulated_counts.csv"

# edgeR results file containing gene ids and FDR values.
EDGER_FILE = "edger.csv"

# Output file containing each tested gene and its classification.
OUTPUT_FILE = "edger_classifications.csv"

# FDR threshold for calling a gene significant.
FDR_CUTOFF = 0.05

# Allow input and output filenames to be overridden from the command line.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) %% 2 != 0) {
  stop("Usage: Rscript src/evaluate_edger.r [--edger-file FILE] [--output FILE]")
}
if (length(args) > 0) {
  for (i in seq(1, length(args), by = 2)) {
    option <- args[[i]]
    value <- args[[i + 1]]
    if (option == "--edger-file") {
      EDGER_FILE <- value
    } else if (option == "--output") {
      OUTPUT_FILE <- value
    } else {
      stop("Unknown option: ", option,
           "\nUsage: Rscript src/evaluate_edger.r [--edger-file FILE] [--output FILE]")
    }
  }
}

# Read the simulation truth and edgeR results.
cat("# Loading simulated gene statuses from:", COUNTS_FILE, "\n")
counts <- read.csv(COUNTS_FILE, check.names = FALSE, stringsAsFactors = FALSE)
cat("# Loading differential expression results from:", EDGER_FILE, "\n")
edger <- read.csv(EDGER_FILE, check.names = FALSE, stringsAsFactors = FALSE)

# Check that the input tables can be joined and classified unambiguously.
if (!all(c("id", "status") %in% names(counts))) {
  stop("Simulated counts file must have id and status columns")
}
if (!all(c("id", "FDR") %in% names(edger))) {
  stop("Differential expression results file must have id and FDR columns")
}
if (anyDuplicated(counts$id)) stop("Gene ids are not unique in simulated counts")
if (anyDuplicated(edger$id)) stop("Gene ids are not unique in differential expression results")
if (anyNA(counts$id) || anyNA(edger$id)) stop("Gene ids cannot be missing")
if (any(!counts$status %in% c("changed", "unchanged"))) {
  stop("Simulated status must be changed or unchanged")
}
if (anyNA(edger$FDR) || !is.numeric(edger$FDR)) {
  stop("edgeR FDR values must be numeric and cannot be missing")
}

# Keep edgeR-tested genes and attach their status from the simulation.
status_index <- match(edger$id, counts$id)
if (anyNA(status_index)) {
  stop("Some edgeR gene ids are missing from simulated counts")
}
results <- data.frame(
  id = edger$id,
  status = counts$status[status_index],
  FDR = edger$FDR,
  stringsAsFactors = FALSE
)

# Assign one of the four confusion-matrix categories to each tested gene.
significant <- results$FDR < FDR_CUTOFF
results$classification <- ifelse(
  results$status == "changed" & significant, "true_positive",
  ifelse(
    results$status == "unchanged" & significant, "false_positive",
    ifelse(results$status == "unchanged", "true_negative", "false_negative")
  )
)

# Report and save the per-gene classifications and category totals.
category_order <- c("true_positive", "false_positive", "true_negative", "false_negative")
category_counts <- table(factor(results$classification, levels = category_order))
cat("# Genes evaluated:", nrow(results), "\n")
cat("# TP:", category_counts[["true_positive"]], "\n")
cat("# FP:", category_counts[["false_positive"]], "\n")
cat("# TN:", category_counts[["true_negative"]], "\n")
cat("# FN:", category_counts[["false_negative"]], "\n")
cat("# Saving classifications to:", OUTPUT_FILE, "\n")
write.csv(results, OUTPUT_FILE, row.names = FALSE, quote = FALSE)
