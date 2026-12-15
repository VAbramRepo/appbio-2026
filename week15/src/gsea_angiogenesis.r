#!/usr/bin/env Rscript

# Run GO GSEA for the angiogenesis term and save its enrichment score plot.
# The ORA result identifies the GO term; the full edgeR table supplies the ranked genes.

# Input over-representation results used to look up the target GO term.
ORA_FILE = "data/rcluster_go.csv"

# Full edgeR results used to construct the ranked gene list.
EDGER_FILE = "data/edger.csv"

# Output GSEA enrichment score plot in PDF format.
OUTPUT_FILE = "data/gsea_angiogenesis.pdf"

# Exact GO Biological Process description to plot.
TERM = "angiogenesis"

# Ranking and GSEA parameters.
MIN_GENE_SET_SIZE = 10
MAX_GENE_SET_SIZE = 500
SEED = 123

# Require clusterProfiler, enrichplot, and human annotation packages.
required_packages <- c("clusterProfiler", "enrichplot", "org.Hs.eg.db", "AnnotationDbi")
missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]
if (length(missing_packages)) {
  stop(
    "Missing R packages: ", paste(missing_packages, collapse = ", "),
    ". Install them in the active Pixi environment."
  )
}

# Find the GO identifier for the exact target term in the ORA results.
cat("# Loading GO term from:", ORA_FILE, "\n")
ora <- read.csv(ORA_FILE, check.names = FALSE, stringsAsFactors = FALSE)
if (!all(c("ID", "Description") %in% names(ora))) {
  stop("ORA results must contain ID and Description columns")
}
target <- ora[
  !is.na(ora$Description) & tolower(trimws(ora$Description)) == tolower(TERM),
  ,
  drop = FALSE
]
target_ids <- unique(target$ID)
if (!length(target_ids)) stop("Term not found in ORA results: ", TERM)
if (length(target_ids) != 1) {
  stop("Term maps to multiple GO IDs in ORA results: ", paste(target_ids, collapse = ", "))
}
target_id <- target_ids[[1]]
cat("# Target GO term:", TERM, "(", target_id, ")\n")

# Read the full differential-expression table for GSEA ranking.
cat("# Loading ranked genes from:", EDGER_FILE, "\n")
edger <- read.csv(EDGER_FILE, check.names = FALSE, stringsAsFactors = FALSE)
required_columns <- c("id", "log2FC", "PValue")
if (!all(required_columns %in% names(edger))) {
  stop("edgeR results must contain columns: ", paste(required_columns, collapse = ", "))
}
if (anyNA(edger$id) || any(!nzchar(edger$id))) {
  stop("Ensembl gene ids cannot be missing or empty")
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

# Map version-stripped Ensembl IDs to Entrez IDs, then create signed ranking scores.
ensembl_ids <- sub("\\.[0-9]+$", "", edger$id)
cat("# Mapping", length(unique(ensembl_ids)), "Ensembl IDs to Entrez IDs\n")
mapping <- AnnotationDbi::select(
  org.Hs.eg.db::org.Hs.eg.db,
  keys = unique(ensembl_ids),
  keytype = "ENSEMBL",
  columns = "ENTREZID"
)
mapping <- unique(mapping[!is.na(mapping$ENTREZID), c("ENSEMBL", "ENTREZID")])
ranked <- merge(
  data.frame(
    ENSEMBL = ensembl_ids,
    log2FC = edger$log2FC,
    PValue = edger$PValue,
    stringsAsFactors = FALSE
  ),
  mapping,
  by = "ENSEMBL"
)
if (!nrow(ranked)) stop("No edgeR gene IDs mapped to Entrez IDs")
ranked$score <- sign(ranked$log2FC) *
  (-log10(pmax(ranked$PValue, .Machine$double.xmin)) +
     abs(ranked$log2FC) * 1e-8)
ranked <- ranked[
  order(-abs(ranked$score), -abs(ranked$log2FC), ranked$ENSEMBL),
  ,
  drop = FALSE
]
duplicate_ids <- sum(duplicated(ranked$ENTREZID))
ranked <- ranked[!duplicated(ranked$ENTREZID), , drop = FALSE]
gene_list <- setNames(ranked$score, ranked$ENTREZID)
gene_list <- sort(gene_list, decreasing = TRUE)
if (anyDuplicated(gene_list)) {
  tied <- duplicated(gene_list) | duplicated(gene_list, fromLast = TRUE)
  gene_list[tied] <- gene_list[tied] -
    which(tied) * .Machine$double.eps * max(1, max(abs(gene_list)))
  gene_list <- sort(gene_list, decreasing = TRUE)
}
cat("# Ranked", length(gene_list), "unique Entrez IDs\n")
if (duplicate_ids) {
  cat("# Discarded", duplicate_ids, "duplicate Entrez mappings\n")
}

# Run preranked GO Biological Process GSEA across the full ranked list.
cat("# Running GO GSEA\n")
set.seed(SEED)
gsea <- clusterProfiler::gseGO(
  geneList = gene_list,
  OrgDb = org.Hs.eg.db::org.Hs.eg.db,
  keyType = "ENTREZID",
  ont = "BP",
  minGSSize = MIN_GENE_SET_SIZE,
  maxGSSize = MAX_GENE_SET_SIZE,
  pvalueCutoff = 1,
  pAdjustMethod = "BH",
  verbose = FALSE,
  seed = TRUE
)
gsea_results <- as.data.frame(gsea)
if (!target_id %in% gsea_results$ID) {
  stop("GSEA did not return target term ", target_id, " (", TERM, ")")
}

# Create the standard running enrichment score plot for the target term.
plot <- enrichplot::gseaplot2(
  gsea,
  geneSetID = target_id,
  title = paste0(TERM, " (", target_id, ")"),
  pvalue_table = FALSE
)
dir.create(dirname(OUTPUT_FILE), showWarnings = FALSE, recursive = TRUE)
cat("# Saving GSEA enrichment score plot to:", OUTPUT_FILE, "\n")
ggplot2::ggsave(
  filename = OUTPUT_FILE,
  plot = plot,
  width = 8.5,
  height = 6,
  units = "in",
  device = "pdf"
)
