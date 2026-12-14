#!/usr/bin/env Rscript

# Find differentially expressed genes with edgeR and plot their z-scored expression.

# Input gene-count matrix with gene IDs, gene names, and sample counts.
COUNTS_FILE <- "counts.csv"

# Input sample design with sample names, groups, and plot colors.
DESIGN_FILE <- "design.csv"

# Output table containing only genes that pass the FDR threshold.
DEG_FILE <- "deg.csv"

# Output heatmap file, saved as a PDF.
HEATMAP_PDF <- "heatmap.pdf"

# Output heatmap file, saved as a PNG.
HEATMAP_PNG <- "heatmap.png"

# Output heatmap clustered with ward.D.
HEATMAP_WARD_D_PNG <- "heatmap_ward.D.png"

# Output heatmap clustered with average linkage.
HEATMAP_AVERAGE_PNG <- "heatmap_average.png"

# Width of the heatmap outputs, in inches.
HEATMAP_WIDTH <- 8

# Height of the heatmap outputs, in inches.
HEATMAP_HEIGHT <- 8

# False discovery rate threshold for calling differentially expressed genes.
FDR_CUTOFF <- 0.05

# Minimum count used by edgeR to filter low-expression genes.
MIN_COUNT <- 10

# Maximum number of the most consistently upregulated genes to label.
N_ANNOTATED_GENES <- 20

# Font size for visible gene-name labels.
LABEL_FONT_SIZE <- 6

# Resolution of the PNG output, in dots per inch.
PNG_DPI <- 300

# Install missing required packages.
if (!requireNamespace("edgeR", quietly = TRUE)) {
  cat("# edgeR is not installed; installing it now\n")
  if (!requireNamespace("BiocManager", quietly = TRUE)) {
    cat("# Installing BiocManager\n")
    install.packages("BiocManager", repos = "https://cloud.r-project.org")
  }
  if (!requireNamespace("BiocManager", quietly = TRUE)) {
    stop("BiocManager installation failed; cannot install edgeR")
  }
  BiocManager::install("edgeR", ask = FALSE, update = FALSE)
  if (!requireNamespace("edgeR", quietly = TRUE)) {
    stop("edgeR installation failed")
  }
}

if (!requireNamespace("pheatmap", quietly = TRUE)) {
  cat("# pheatmap is not installed; installing it now\n")
  install.packages("pheatmap", repos = "https://cloud.r-project.org")
  if (!requireNamespace("pheatmap", quietly = TRUE)) {
    stop("pheatmap installation failed")
  }
}

# Read inputs and verify sample and annotation columns.
cat("# Loading gene counts from:", COUNTS_FILE, "\n")
counts <- read.csv(COUNTS_FILE, check.names = FALSE, stringsAsFactors = FALSE)
cat("# Loading sample design from:", DESIGN_FILE, "\n")
design <- read.csv(DESIGN_FILE, check.names = FALSE, stringsAsFactors = FALSE)

if (!all(c("id", "name") %in% names(counts))) {
  stop("Counts file must contain id and name columns")
}
if (!all(c("sample", "group", "color") %in% names(design))) {
  stop("Design file must contain sample, group, and color columns")
}
if (anyNA(counts$id) || anyDuplicated(counts$id)) {
  stop("Gene IDs in the counts file must be present and unique")
}
if (anyNA(design$sample) || anyDuplicated(design$sample)) {
  stop("Sample names in the design file must be present and unique")
}
if (anyNA(design$group) || anyNA(design$color) ||
    any(!grepl("^#[[:xdigit:]]{6}$", design$color))) {
  stop("Design groups must be present and colors must be six-digit hex values")
}
if (length(unique(design$group)) != 2L) {
  stop("Design file must contain exactly two groups for this comparison")
}
if (any(table(design$group) < 2L)) {
  stop("Each group must contain at least two samples")
}

sample_names <- design$sample
missing_samples <- setdiff(sample_names, names(counts))
if (length(missing_samples) > 0L) {
  stop("Count file is missing design samples: ", paste(missing_samples, collapse = ", "))
}

# Build an integer count matrix in the sample-design order.
count_matrix <- as.matrix(counts[, sample_names, drop = FALSE])
storage.mode(count_matrix) <- "numeric"
if (anyNA(count_matrix) || any(!is.finite(count_matrix)) || any(count_matrix < 0)) {
  stop("Gene counts must be finite, non-negative numeric values")
}
if (any(count_matrix != floor(count_matrix)) ||
    any(count_matrix > .Machine$integer.max)) {
  stop("edgeR requires counts to be whole numbers within the integer range")
}
storage.mode(count_matrix) <- "integer"
rownames(count_matrix) <- counts$id

design$group <- factor(design$group, levels = unique(design$group))
rownames(design) <- design$sample
design_matrix <- stats::model.matrix(~group, data = design)
annotation_col <- data.frame(group = design$group, row.names = design$sample)
group_colors <- setNames(design$color, as.character(design$group))
group_colors <- group_colors[!duplicated(names(group_colors))]

# Filter low-count genes and fit the edgeR quasi-likelihood model.
cat("# Creating edgeR count object and filtering low-count genes\n")
dge <- edgeR::DGEList(counts = count_matrix, group = design$group)
keep <- edgeR::filterByExpr(dge, design = design_matrix, min.count = MIN_COUNT)
if (!any(keep)) {
  stop("No genes passed edgeR's expression filter")
}
dge <- dge[keep, , keep.lib.sizes = FALSE]
dge <- edgeR::calcNormFactors(dge)

cat("# Estimating dispersion and testing differential expression with edgeR\n")
dge <- edgeR::estimateDisp(dge, design_matrix)
fit <- edgeR::glmQLFit(dge, design_matrix, robust = TRUE)
test <- edgeR::glmQLFTest(fit, coef = 2L)
all_results <- edgeR::topTags(test, n = Inf, sort.by = "none")$table

# Save significant genes with their identifiers, annotations, and test statistics.
significant <- all_results$FDR < FDR_CUTOFF
significant[is.na(significant)] <- FALSE
deg_results <- all_results[significant, , drop = FALSE]
deg_ids <- rownames(deg_results)
gene_annotations <- counts[
  match(deg_ids, counts$id),
  c("id", "name"),
  drop = FALSE
]
deg_table <- data.frame(
  gene_annotations,
  logFC = deg_results$logFC,
  logCPM = deg_results$logCPM,
  F = deg_results$F,
  PValue = deg_results$PValue,
  FDR = deg_results$FDR,
  check.names = FALSE,
  stringsAsFactors = FALSE
)

cat("# Differentially expressed genes at FDR <", FDR_CUTOFF, ":",
    nrow(deg_table), "\n")
cat("# Saving DEG results to:", DEG_FILE, "\n")
write.csv(deg_table, DEG_FILE, row.names = FALSE, quote = FALSE)

if (nrow(deg_table) == 0L) {
  stop("No genes passed the FDR cutoff; deg.csv was saved, but no heatmap can be generated")
}

# Calculate TMM-normalized log-CPM values and row-wise z-scores for DEGs.
cat("# Calculating normalized expression and row z-scores for DEGs\n")
log_cpm <- edgeR::cpm(dge, log = TRUE, prior.count = 2)
heatmap_matrix <- log_cpm[deg_ids, , drop = FALSE]
gene_sd <- apply(heatmap_matrix, 1, stats::sd)
variable_genes <- is.finite(gene_sd) & gene_sd > 0
heatmap_matrix <- heatmap_matrix[variable_genes, , drop = FALSE]
if (nrow(heatmap_matrix) == 0L) {
  stop("All significant genes have zero or invalid variance; cannot generate heatmap")
}

# Rank DEGs by within-group variation in the group where each gene is upregulated.
group_levels <- levels(design$group)
deg_log_fc <- all_results[rownames(heatmap_matrix), "logFC"]
upregulated_group <- ifelse(deg_log_fc > 0, group_levels[2], group_levels[1])
consistency_sd <- vapply(seq_len(nrow(heatmap_matrix)), function(i) {
  gene_id <- rownames(heatmap_matrix)[i]
  group_samples <- design$sample[design$group == upregulated_group[i]]
  stats::sd(log_cpm[gene_id, group_samples])
}, numeric(1))
ranked_genes <- rownames(heatmap_matrix)[order(consistency_sd, na.last = NA)]
annotated_genes <- head(ranked_genes, N_ANNOTATED_GENES)
row_labels <- rep("", nrow(heatmap_matrix))
names(row_labels) <- rownames(heatmap_matrix)
gene_names <- counts$name[match(annotated_genes, counts$id)]
missing_gene_names <- is.na(gene_names) | gene_names == ""
gene_names[missing_gene_names] <- annotated_genes[missing_gene_names]
row_labels[annotated_genes] <- make.unique(gene_names)
cat("# Annotating", length(annotated_genes),
    "most consistent genes by gene name\n")

heatmap_matrix <- t(scale(t(heatmap_matrix)))

# Reposition selected row labels while varying only the clustering method.
save_heatmap <- function(filename, format, clustering_method) {
  cat("# Saving DEG z-score heatmap to:", filename, "\n")
  heatmap <- pheatmap::pheatmap(
    heatmap_matrix,
    scale = "none",
    show_rownames = TRUE,
    labels_row = row_labels,
    fontsize_row = LABEL_FONT_SIZE,
    annotation_col = annotation_col,
    annotation_colors = list(group = group_colors),
    clustering_method = clustering_method,
    main = "Differentially expressed genes (row z-scores)",
    silent = TRUE
  )

  row_names_index <- which(heatmap$gtable$layout$name == "row_names")
  if (length(row_names_index) != 1L) {
    stop("Could not locate row labels in the pheatmap layout")
  }
  row_names_grob <- heatmap$gtable$grobs[[row_names_index]]
  labeled_rows <- which(nzchar(row_names_grob$label))
  if (length(labeled_rows) > 0L) {
    row_y <- as.numeric(row_names_grob$y[labeled_rows])
    label_order <- order(row_y, decreasing = TRUE)
    row_y <- row_y[label_order]
    labels <- row_names_grob$label[labeled_rows][label_order]
    label_y <- if (length(labels) == 1L) {
      0.5
    } else {
      seq(0.95, 0.05, length.out = length(labels))
    }

    connectors <- grid::segmentsGrob(
      x0 = grid::unit(rep(0.02, length(labels)), "npc"),
      y0 = grid::unit(row_y, "npc"),
      x1 = grid::unit(rep(0.12, length(labels)), "npc"),
      y1 = grid::unit(label_y, "npc"),
      gp = grid::gpar(col = "grey60", lwd = 0.5)
    )
    staggered_labels <- grid::textGrob(
      label = labels,
      x = grid::unit(rep(0.14, length(labels)), "npc"),
      y = grid::unit(label_y, "npc"),
      just = c("left", "center"),
      gp = grid::gpar(fontsize = LABEL_FONT_SIZE)
    )
    heatmap$gtable$grobs[[row_names_index]] <- grid::grobTree(
      connectors,
      staggered_labels
    )
  }

  if (format == "pdf") {
    grDevices::pdf(filename, width = HEATMAP_WIDTH, height = HEATMAP_HEIGHT)
  } else if (format == "png") {
    grDevices::png(
      filename,
      width = HEATMAP_WIDTH,
      height = HEATMAP_HEIGHT,
      units = "in",
      res = PNG_DPI
    )
  } else {
    stop("Unsupported heatmap output format: ", format)
  }
  grid::grid.newpage()
  grid::grid.draw(heatmap$gtable)
  grDevices::dev.off()
}

save_heatmap(HEATMAP_PDF, "pdf", "complete")
save_heatmap(HEATMAP_PNG, "png", "complete")
save_heatmap(HEATMAP_WARD_D_PNG, "png", "ward.D")
save_heatmap(HEATMAP_AVERAGE_PNG, "png", "average")
