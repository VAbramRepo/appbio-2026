#!/usr/bin/env Rscript

# Run preranked gene-set enrichment on the edgeR results using MSigDB Hallmark.

# Input edgeR results; the name column must contain human gene symbols.
INPUT_FILE = "data/edger.csv"

# Output fgsea results.
OUTPUT_FILE = "data/fgsea.csv"

# Species used to retrieve the matching MSigDB gene symbols.
SPECIES = "Homo sapiens"

# Minimum and maximum pathway sizes tested by fgsea.
MIN_SIZE = 15
MAX_SIZE = 500

# Require the analysis packages and report how to install them if missing.
if (!requireNamespace("fgsea", quietly = TRUE)) {
  stop("Package 'fgsea' is required. Install it with BiocManager::install('fgsea').")
}
if (!requireNamespace("msigdbr", quietly = TRUE)) {
  stop("Package 'msigdbr' is required. Install it with install.packages('msigdbr').")
}

# Read the full differential-expression table and validate the ranking columns.
cat("# Loading edgeR results from:", INPUT_FILE, "\n")
edger <- read.csv(INPUT_FILE, check.names = FALSE, stringsAsFactors = FALSE)
required <- c("name", "log2FC", "PValue")
if (!all(required %in% names(edger))) {
  stop("edgeR results must contain columns: ", paste(required, collapse = ", "))
}
if (!is.numeric(edger$log2FC) || !is.numeric(edger$PValue)) {
  stop("log2FC and PValue columns must be numeric")
}
if (anyNA(edger$log2FC) || any(!is.finite(edger$log2FC))) {
  stop("log2FC values must be finite and cannot be missing")
}
if (anyNA(edger$PValue) || any(!is.finite(edger$PValue)) ||
    any(edger$PValue < 0 | edger$PValue > 1)) {
  stop("PValue values must be finite numbers between 0 and 1")
}

# Rank all genes by signed significance, using effect size to break ties.
symbols <- trimws(as.character(edger$name))
valid <- !is.na(symbols) & nzchar(symbols)
if (!any(valid)) stop("No non-empty gene symbols found in the name column")
ranked <- data.frame(
  symbol = symbols[valid],
  log2FC = edger$log2FC[valid],
  PValue = edger$PValue[valid],
  stringsAsFactors = FALSE
)
ranked$score <- sign(ranked$log2FC) *
  (-log10(pmax(ranked$PValue, .Machine$double.xmin)) +
     abs(ranked$log2FC) * 1e-8)
ranked <- ranked[order(-abs(ranked$score), -abs(ranked$log2FC), ranked$symbol), ]
duplicate_symbols <- sum(duplicated(ranked$symbol))
ranked <- ranked[!duplicated(ranked$symbol), ]
stats <- setNames(ranked$score, ranked$symbol)
stats <- sort(stats, decreasing = TRUE)
if (anyDuplicated(stats)) {
  tied <- duplicated(stats) | duplicated(stats, fromLast = TRUE)
  stats[tied] <- stats[tied] -
    which(tied) * .Machine$double.eps * max(1, max(abs(stats)))
  stats <- sort(stats, decreasing = TRUE)
}
cat("# Ranked", length(stats), "unique gene symbols\n")
if (duplicate_symbols) {
  cat("# Discarded", duplicate_symbols, "duplicate gene symbols, keeping the strongest-ranked row\n")
}

# Retrieve the Hallmark collection using the installed msigdbr API version.
cat("# Loading MSigDB Hallmark gene sets for", SPECIES, "\n")
msigdbr_args <- list(species = SPECIES)
msigdbr_formals <- names(formals(msigdbr::msigdbr))
if ("collection" %in% msigdbr_formals) {
  msigdbr_args$collection <- "H"
} else if ("category" %in% msigdbr_formals) {
  msigdbr_args$category <- "H"
} else {
  stop("Unsupported msigdbr version: no collection or category argument")
}
msig <- do.call(msigdbr::msigdbr, msigdbr_args)
if (!all(c("gs_name", "gene_symbol") %in% names(msig))) {
  stop("msigdbr output must contain gs_name and gene_symbol columns")
}
pathways <- lapply(split(msig$gene_symbol, msig$gs_name), unique)
pathways <- pathways[lengths(pathways) >= MIN_SIZE]
if (!length(pathways)) stop("No Hallmark gene sets meet MIN_SIZE")
overlap <- length(intersect(names(stats), unique(unlist(pathways, use.names = FALSE))))
cat("# Gene symbols overlapping Hallmark sets:", overlap, "\n")
if (overlap < MIN_SIZE) {
  stop("Too few edgeR gene symbols overlap the Hallmark gene sets")
}

# Run fgsea on the ranked genes and format leading-edge genes for CSV output.
cat("# Running fgsea on", length(pathways), "Hallmark gene sets\n")
result <- fgsea::fgsea(
  pathways = pathways,
  stats = stats,
  minSize = MIN_SIZE,
  maxSize = MAX_SIZE,
  eps = 0
)
result <- as.data.frame(result)
result$leadingEdge <- vapply(
  result$leadingEdge,
  paste,
  FUN.VALUE = character(1),
  collapse = ";"
)
result <- result[order(result$padj, result$pval), , drop = FALSE]
rownames(result) <- NULL

# Save enrichment scores, adjusted p-values, and leading-edge genes.
dir.create(dirname(OUTPUT_FILE), showWarnings = FALSE, recursive = TRUE)
cat("# Saving fgsea results to:", OUTPUT_FILE, "\n")
write.csv(result, OUTPUT_FILE, row.names = FALSE, quote = FALSE)
