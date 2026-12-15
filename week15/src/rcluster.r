#!/usr/bin/env Rscript

# Test GO Biological Process enrichment for up- and down-regulated edgeR genes.

# Input edgeR results.
INPUT_FILE = "data/edger.csv"

# Output combined GO enrichment results.
OUTPUT_FILE = "data/rcluster_go.csv"

# FDR threshold used to select differentially expressed genes.
FDR_CUTOFF = 0.05

# Adjusted-p-value threshold used to report enriched GO terms.
PADJ_CUTOFF = 0.05

# Minimum and maximum GO term sizes included in the test.
MIN_GENE_SET_SIZE = 10
MAX_GENE_SET_SIZE = 500

# Require the enrichment and human annotation packages from the active R environment.
required_packages <- c("clusterProfiler", "org.Hs.eg.db", "AnnotationDbi")
missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]
if (length(missing_packages)) {
  stop(
    "Missing R packages: ", paste(missing_packages, collapse = ", "),
    ". Install them in the active Pixi environment and run `pixi install`."
  )
}


# Read the edgeR table and validate the columns used for ID mapping and selection.
cat("# Loading edgeR results from:", INPUT_FILE, "\n")
edger <- read.csv(INPUT_FILE, check.names = FALSE, stringsAsFactors = FALSE)
required_columns <- c("id", "log2FC", "FDR")
if (!all(required_columns %in% names(edger))) {
  stop("edgeR results must contain columns: ", paste(required_columns, collapse = ", "))
}
if (anyNA(edger$id) || any(!nzchar(edger$id)) || anyDuplicated(edger$id)) {
  stop("Ensembl gene ids must be present and unique")
}
if (!is.numeric(edger$log2FC) || !is.numeric(edger$FDR)) {
  stop("log2FC and FDR columns must be numeric")
}
if (anyNA(edger$log2FC) || any(!is.finite(edger$log2FC))) {
  stop("log2FC values must be finite and cannot be missing")
}
if (anyNA(edger$FDR) || any(!is.finite(edger$FDR)) ||
    any(edger$FDR < 0 | edger$FDR > 1)) {
  stop("FDR values must be finite numbers between 0 and 1")
}

# Map version-stripped Ensembl ids to Entrez ids for clusterProfiler.
ensembl_ids <- sub("\\.[0-9]+$", "", edger$id)
cat("# Mapping", length(unique(ensembl_ids)), "Ensembl ids to Entrez ids\n")
mapping <- AnnotationDbi::select(
  org.Hs.eg.db::org.Hs.eg.db,
  keys = unique(ensembl_ids),
  keytype = "ENSEMBL",
  columns = "ENTREZID"
)
mapping <- unique(mapping[!is.na(mapping$ENTREZID), c("ENSEMBL", "ENTREZID")])
mapped <- merge(
  data.frame(
    ENSEMBL = ensembl_ids,
    log2FC = edger$log2FC,
    FDR = edger$FDR,
    stringsAsFactors = FALSE
  ),
  mapping,
  by = "ENSEMBL"
)
if (!nrow(mapped)) stop("No edgeR gene ids mapped to Entrez ids")

# Use all mapped tested genes as the background for separate up/down tests.
universe <- unique(mapped$ENTREZID)
up_genes <- unique(mapped$ENTREZID[
  mapped$FDR < FDR_CUTOFF & mapped$log2FC > 0
])
down_genes <- unique(mapped$ENTREZID[
  mapped$FDR < FDR_CUTOFF & mapped$log2FC < 0
])
cat("# Mapped background genes:", length(universe), "\n")
cat("# Up-regulated genes at FDR <", FDR_CUTOFF, ":", length(up_genes), "\n")
cat("# Down-regulated genes at FDR <", FDR_CUTOFF, ":", length(down_genes), "\n")

# Run GO Biological Process over-representation analysis for one direction.
run_go <- function(genes, direction) {
  if (!length(genes)) {
    cat("# No", direction, "genes passed the FDR cutoff; skipping\n")
    return(NULL)
  }
  cat("# Testing GO Biological Process enrichment for", direction, "genes\n")
  result <- clusterProfiler::enrichGO(
    gene = genes,
    universe = universe,
    OrgDb = org.Hs.eg.db::org.Hs.eg.db,
    keyType = "ENTREZID",
    ont = "BP",
    pAdjustMethod = "BH",
    pvalueCutoff = 1,
    qvalueCutoff = 1,
    minGSSize = MIN_GENE_SET_SIZE,
    maxGSSize = MAX_GENE_SET_SIZE,
    readable = TRUE
  )
  result <- as.data.frame(result)
  if (!nrow(result)) {
    cat("# No GO terms returned for", direction, "genes\n")
    return(NULL)
  }
  result <- result[result$p.adjust <= PADJ_CUTOFF, , drop = FALSE]
  if (!nrow(result)) {
    cat("# No GO terms passed the adjusted p-value cutoff for", direction, "genes\n")
    return(NULL)
  }
  result$direction <- direction
  result
}

# Combine and save significant GO terms from both directions.
results <- Filter(Negate(is.null), list(
  run_go(up_genes, "up"),
  run_go(down_genes, "down")
))
if (length(results)) {
  output <- do.call(rbind, results)
  output <- output[order(output$direction, output$p.adjust), , drop = FALSE]
} else {
  output <- data.frame(
    ID = character(),
    Description = character(),
    GeneRatio = character(),
    BgRatio = character(),
    pvalue = numeric(),
    p.adjust = numeric(),
    qvalue = numeric(),
    geneID = character(),
    Count = integer(),
    direction = character(),
    stringsAsFactors = FALSE
  )
}
rownames(output) <- NULL
dir.create(dirname(OUTPUT_FILE), showWarnings = FALSE, recursive = TRUE)
cat("# Significant GO terms:", nrow(output), "\n")
cat("# Saving enrichment results to:", OUTPUT_FILE, "\n")
write.csv(output, OUTPUT_FILE, row.names = FALSE)
