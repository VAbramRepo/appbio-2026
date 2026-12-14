#!/usr/bin/env Rscript

# Create PCA plots from DESeq2 variance-stabilized RNA-seq counts.

# Input gene-count matrix with gene IDs, gene names, and sample counts.
COUNTS_FILE <- "counts.csv"

# Input sample design with sample names, groups, and plot colors.
DESIGN_FILE <- "design.csv"

# Output PCA plot in PDF format.
PCA_PDF <- "pca.pdf"

# Output PCA plot in PNG format.
PCA_PNG <- "pca.png"

# Output PCA plot with gene loadings in PDF format.
PCA_WITH_LOADINGS_PDF <- "pca_with_loadings.pdf"

# Output PCA plot with gene loadings in PNG format.
PCA_WITH_LOADINGS_PNG <- "pca_with_loadings.png"

# Width of both output plots, in inches.
PLOT_WIDTH <- 8

# Height of both output plots, in inches.
PLOT_HEIGHT <- 6

# Resolution of the PNG output, in dots per inch.
PNG_DPI <- 300

# Fraction of the lowest-variance genes to exclude from PCA.
REMOVE_VAR <- 0.1

# Distribution used to calculate group ellipses; "t" requires MASS.
ELLIPSE_TYPE <- "t"

# Install missing Bioconductor dependencies without updating installed packages.
bioc_packages <- c("DESeq2", "PCAtools")
missing_packages <- bioc_packages[
  !vapply(bioc_packages, requireNamespace, logical(1), quietly = TRUE)
]
if (length(missing_packages) > 0) {
  cat("# Installing missing Bioconductor packages:",
      paste(missing_packages, collapse = ", "), "\n")
  if (!requireNamespace("BiocManager", quietly = TRUE)) {
    cat("# Installing BiocManager\n")
    install.packages("BiocManager", repos = "https://cloud.r-project.org")
  }
  if (!requireNamespace("BiocManager", quietly = TRUE)) {
    stop("BiocManager installation failed; cannot install Bioconductor packages")
  }
  BiocManager::install(missing_packages, ask = FALSE, update = FALSE)
  missing_packages <- bioc_packages[
    !vapply(bioc_packages, requireNamespace, logical(1), quietly = TRUE)
  ]
  if (length(missing_packages) > 0) {
    stop("Package installation failed: ", paste(missing_packages, collapse = ", "))
  }
}

if (ELLIPSE_TYPE == "t" && !requireNamespace("MASS", quietly = TRUE)) {
  cat("# MASS is not installed; installing it to calculate t-distribution ellipses\n")
  install.packages("MASS", repos = "https://cloud.r-project.org")
  if (!requireNamespace("MASS", quietly = TRUE)) {
    stop("MASS installation failed; cannot calculate t-distribution ellipses")
  }
}

cat("# Loading gene counts from:", COUNTS_FILE, "\n")
counts <- read.csv(COUNTS_FILE, check.names = FALSE, stringsAsFactors = FALSE)
cat("# Loading sample design from:", DESIGN_FILE, "\n")
design <- read.csv(DESIGN_FILE, check.names = FALSE, stringsAsFactors = FALSE)

# Confirm that sample metadata and count columns can be matched unambiguously.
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

sample_names <- setdiff(names(counts), c("id", "name"))
if (!setequal(sample_names, design$sample)) {
  stop("Count sample columns must exactly match sample names in the design file")
}
if (anyNA(design$group) || anyNA(design$color) ||
    any(!grepl("^#[[:xdigit:]]{6}$", design$color))) {
  stop("Design groups must be present and colors must be six-digit hex values")
}

# Verify raw counts meet DESeq2's integer-count requirements.
count_matrix <- as.matrix(counts[, sample_names, drop = FALSE])
storage.mode(count_matrix) <- "numeric"
if (anyNA(count_matrix) || any(!is.finite(count_matrix)) || any(count_matrix < 0)) {
  stop("Gene counts must be finite, non-negative numeric values")
}
if (any(count_matrix != floor(count_matrix)) ||
    any(count_matrix > .Machine$integer.max)) {
  stop("DESeq2 requires counts to be whole numbers within the integer range")
}
library_sizes <- colSums(count_matrix)
if (any(library_sizes <= 0)) {
  stop("Every sample must have a positive total count")
}
storage.mode(count_matrix) <- "integer"
rownames(count_matrix) <- counts$id

# Match metadata to count columns and set the design variable as a factor.
metadata <- design[match(sample_names, design$sample), , drop = FALSE]
rownames(metadata) <- metadata$sample
metadata$group <- factor(metadata$group)
group_colors <- setNames(metadata$color, metadata$group)
group_colors <- group_colors[!duplicated(names(group_colors))]

# Calculate the DESeq2 variance-stabilizing transformation for visualization.
cat("# Calculating DESeq2 variance-stabilizing transformation\n")
dds <- DESeq2::DESeqDataSetFromMatrix(
  countData = count_matrix,
  colData = metadata,
  design = ~ group
)
vst_data <- DESeq2::vst(dds, blind = TRUE)
vst_matrix <- SummarizedExperiment::assay(vst_data)

# Calculate principal components from the transformed counts.
cat("# Running PCA with PCAtools\n")
pca_result <- PCAtools::pca(
  mat = vst_matrix,
  metadata = metadata,
  removeVar = REMOVE_VAR,
  scale = TRUE
)

# Create the sample-only PCA plot.
pca_plot <- PCAtools::biplot(
  pca_result,
  showLoadings = FALSE,
  labSize = 5,
  pointSize = 5,
  sizeLoadingsNames = 5,
  colby = "group",
  colkey = group_colors,
  ellipse = TRUE,
  ellipseType = ELLIPSE_TYPE,
  ellipseLevel = 0.95,
  lab = rownames(metadata),
  title = "PCA of RNA-seq samples (DESeq2 VST)",
  legendPosition = "right",
  returnPlot = TRUE
)

cat("# Saving PCA plot to:", PCA_PDF, "\n")
ggplot2::ggsave(
  filename = PCA_PDF,
  plot = pca_plot,
  width = PLOT_WIDTH,
  height = PLOT_HEIGHT
)
cat("# Saving PCA plot to:", PCA_PNG, "\n")
ggplot2::ggsave(
  filename = PCA_PNG,
  plot = pca_plot,
  width = PLOT_WIDTH,
  height = PLOT_HEIGHT,
  dpi = PNG_DPI
)

# Create a second PCA plot with gene loadings overlaid.
pca_with_loadings_plot <- PCAtools::biplot(
  pca_result,
  showLoadings = TRUE,
  labSize = 5,
  pointSize = 5,
  sizeLoadingsNames = 5,
  colby = "group",
  colkey = group_colors,
  ellipse = TRUE,
  ellipseType = ELLIPSE_TYPE,
  ellipseLevel = 0.95,
  lab = rownames(metadata),
  title = "PCA of RNA-seq samples with gene loadings (DESeq2 VST)",
  legendPosition = "right",
  returnPlot = TRUE
)

cat("# Saving PCA plot with loadings to:", PCA_WITH_LOADINGS_PDF, "\n")
ggplot2::ggsave(
  filename = PCA_WITH_LOADINGS_PDF,
  plot = pca_with_loadings_plot,
  width = PLOT_WIDTH,
  height = PLOT_HEIGHT
)
cat("# Saving PCA plot with loadings to:", PCA_WITH_LOADINGS_PNG, "\n")
ggplot2::ggsave(
  filename = PCA_WITH_LOADINGS_PNG,
  plot = pca_with_loadings_plot,
  width = PLOT_WIDTH,
  height = PLOT_HEIGHT,
  dpi = PNG_DPI
)
