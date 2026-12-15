#!/usr/bin/env Rscript

# Plot the top clusterProfiler GO enrichments as a lollipop chart.

# Input GO enrichment results.
INPUT_FILE = "data/rcluster_go.csv"

# Output lollipop plot in PDF format.
OUTPUT_FILE = "data/rcluster_lollipop.pdf"

# Output lollipop plot in PNG format.
PNG_FILE = "data/rcluster_lollipop.png"

# Resolution for the PNG plot in dots per inch.
PNG_DPI = 300

# Maximum number of enrichments to show, selected by adjusted p-value.
TOP_N = 20

# Require ggplot2 and report how to install it if missing.
if (!requireNamespace("ggplot2", quietly = TRUE)) {
  stop("Package 'ggplot2' is required. Install it with install.packages('ggplot2').")
}

# Read enrichment results and validate the columns used by the plot.
cat("# Loading GO enrichment results from:", INPUT_FILE, "\n")
enrichment <- read.csv(INPUT_FILE, check.names = FALSE, stringsAsFactors = FALSE)
required <- c("Description", "GeneRatio", "p.adjust", "Count", "direction")
if (!all(required %in% names(enrichment))) {
  stop("GO results must contain columns: ", paste(required, collapse = ", "))
}
if (!is.numeric(enrichment$p.adjust) || !is.numeric(enrichment$Count)) {
  stop("p.adjust and Count columns must be numeric")
}
if (any(enrichment$p.adjust < 0 | enrichment$p.adjust > 1, na.rm = TRUE)) {
  stop("Adjusted p-values must be between 0 and 1")
}
if (anyNA(enrichment$direction) ||
    any(!enrichment$direction %in% c("up", "down"))) {
  stop("direction values must be 'up' or 'down'")
}

# Convert clusterProfiler's fractional GeneRatio strings to numeric values.
ratio_text <- as.character(enrichment$GeneRatio)
if (anyNA(ratio_text) || any(!grepl("^[0-9]+/[0-9]+$", ratio_text))) {
  stop("GeneRatio values must be fractions such as '12/300'")
}
ratio_parts <- strsplit(ratio_text, "/", fixed = TRUE)
enrichment$gene_ratio <- vapply(
  ratio_parts,
  function(part) as.numeric(part[1]) / as.numeric(part[2]),
  numeric(1)
)
if (any(!is.finite(enrichment$gene_ratio))) {
  stop("GeneRatio fractions must have positive denominators")
}

# Select the top results and create distinct labels for each direction.
valid <- !is.na(enrichment$Description) & nzchar(enrichment$Description) &
  is.finite(enrichment$p.adjust) & is.finite(enrichment$Count)
plot_data <- enrichment[valid, , drop = FALSE]
if (!nrow(plot_data)) stop("No GO terms have valid descriptions and adjusted p-values")
plot_data <- plot_data[
  order(plot_data$p.adjust, plot_data$Description, plot_data$direction),
  ,
  drop = FALSE
]
plot_data <- head(plot_data, TOP_N)
plot_data$label <- make.unique(paste0(plot_data$Description, " (", plot_data$direction, ")"))
plot_data$significance <- -log10(pmax(plot_data$p.adjust, .Machine$double.xmin))
plot_data$label <- factor(plot_data$label, levels = rev(plot_data$label))
cat("# Plotting", nrow(plot_data), "most significant GO enrichments\n")

# Draw GeneRatio lollipops, using point color for significance and shape for direction.
plot <- ggplot2::ggplot(plot_data, ggplot2::aes(y = label)) +
  ggplot2::geom_segment(
    ggplot2::aes(x = 0, xend = gene_ratio, yend = label),
    color = "grey70",
    linewidth = 0.7
  ) +
  ggplot2::geom_point(
    ggplot2::aes(
      x = gene_ratio,
      size = Count,
      color = significance,
      shape = direction
    ),
    alpha = 0.9
  ) +
  ggplot2::scale_color_gradient(
    low = "#2166AC",
    high = "#B2182B",
    name = expression(-log[10](FDR))
  ) +
  ggplot2::scale_shape_manual(values = c(up = 16, down = 17), name = "Direction") +
  ggplot2::scale_size_continuous(range = c(2.5, 7), name = "Gene count") +
  ggplot2::scale_x_continuous(
    expand = ggplot2::expansion(mult = c(0.02, 0.1)),
    labels = function(x) paste0(format(round(x * 100, 1), trim = TRUE), "%")
  ) +
  ggplot2::labs(
    title = "Top GO Biological Process enrichments",
    x = "Gene ratio",
    y = NULL
  ) +
  ggplot2::theme_minimal(base_size = 12) +
  ggplot2::theme(
    panel.grid.major.y = ggplot2::element_blank(),
    panel.grid.minor = ggplot2::element_blank(),
    plot.title = ggplot2::element_text(face = "bold")
  )

# Save PDF and high-resolution PNG plots with height scaled to the number of enrichments.
dir.create(dirname(OUTPUT_FILE), showWarnings = FALSE, recursive = TRUE)
dir.create(dirname(PNG_FILE), showWarnings = FALSE, recursive = TRUE)
plot_height <- max(5, 1 + 0.35 * nrow(plot_data))
cat("# Saving lollipop plot to:", OUTPUT_FILE, "\n")
ggplot2::ggsave(
  filename = OUTPUT_FILE,
  plot = plot,
  width = 10,
  height = plot_height,
  units = "in",
  device = "pdf"
)
cat("# Saving lollipop plot to:", PNG_FILE, "\n")
ggplot2::ggsave(
  filename = PNG_FILE,
  plot = plot,
  width = 10,
  height = plot_height,
  units = "in",
  dpi = PNG_DPI,
  device = "png"
)
