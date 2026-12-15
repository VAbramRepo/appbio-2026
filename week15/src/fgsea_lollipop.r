#!/usr/bin/env Rscript

# Plot the top fgsea pathways as a lollipop chart.

# Input fgsea results.
INPUT_FILE = "data/fgsea.csv"

# Output lollipop plot in PDF format.
OUTPUT_FILE = "data/fgsea_lollipop.pdf"

# Output lollipop plot in PNG format.
PNG_FILE = "data/fgsea_lollipop.png"

# Resolution for the PNG plot in dots per inch.
PNG_DPI = 300

# Maximum number of pathways to show, selected by adjusted p-value.
TOP_N = 20

# Require ggplot2 and report how to install it if missing.
if (!requireNamespace("ggplot2", quietly = TRUE)) {
  stop("Package 'ggplot2' is required. Install it with install.packages('ggplot2').")
}

# Read the enrichment results and validate the columns used by the plot.
cat("# Loading fgsea results from:", INPUT_FILE, "\n")
fgsea <- read.csv(INPUT_FILE, check.names = FALSE, stringsAsFactors = FALSE)
required <- c("pathway", "NES", "padj")
if (!all(required %in% names(fgsea))) {
  stop("fgsea results must contain columns: ", paste(required, collapse = ", "))
}
if (!is.numeric(fgsea$NES) || !is.numeric(fgsea$padj)) {
  stop("NES and padj columns must be numeric")
}
if (any(fgsea$padj < 0 | fgsea$padj > 1, na.rm = TRUE)) {
  stop("Adjusted p-values must be between 0 and 1")
}

# Keep the top pathways by adjusted p-value and prepare readable labels.
valid <- !is.na(fgsea$pathway) & nzchar(fgsea$pathway) &
  is.finite(fgsea$NES) & is.finite(fgsea$padj)
plot_data <- fgsea[valid, , drop = FALSE]
if (!nrow(plot_data)) stop("No pathways have valid NES and adjusted p-values")
plot_data <- plot_data[order(plot_data$padj, plot_data$pathway), , drop = FALSE]
plot_data <- head(plot_data, TOP_N)
plot_data$significance <- -log10(pmax(plot_data$padj, .Machine$double.xmin))
plot_data$label <- sub("^HALLMARK_", "", plot_data$pathway)
plot_data$label <- tools::toTitleCase(tolower(gsub("_", " ", plot_data$label)))
plot_data <- plot_data[order(plot_data$NES), , drop = FALSE]
plot_data$label <- factor(plot_data$label, levels = plot_data$label)
cat("# Plotting", nrow(plot_data), "pathways\n")

# Draw normalized enrichment scores, colored by direction and sized by significance.
plot <- ggplot2::ggplot(plot_data, ggplot2::aes(y = label)) +
  ggplot2::geom_vline(xintercept = 0, color = "grey75", linewidth = 0.5) +
  ggplot2::geom_segment(
    ggplot2::aes(x = 0, xend = NES, yend = label),
    color = "grey70",
    linewidth = 0.7
  ) +
  ggplot2::geom_point(
    ggplot2::aes(x = NES, size = significance, color = NES),
    alpha = 0.9
  ) +
  ggplot2::scale_color_gradient2(
    low = "#2166AC",
    mid = "#F7F7F7",
    high = "#B2182B",
    midpoint = 0,
    name = "NES"
  ) +
  ggplot2::scale_size_continuous(
    range = c(2.5, 6),
    name = expression(-log[10](FDR))
  ) +
  ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = c(0.05, 0.12))) +
  ggplot2::labs(
    title = "FGSEA Hallmark pathway enrichment",
    x = "Normalized enrichment score (NES)",
    y = NULL
  ) +
  ggplot2::theme_minimal(base_size = 12) +
  ggplot2::theme(
    panel.grid.major.y = ggplot2::element_blank(),
    panel.grid.minor = ggplot2::element_blank(),
    plot.title = ggplot2::element_text(face = "bold")
  )

# Save PDF and high-resolution PNG plots with height scaled to the number of pathways.
dir.create(dirname(OUTPUT_FILE), showWarnings = FALSE, recursive = TRUE)
dir.create(dirname(PNG_FILE), showWarnings = FALSE, recursive = TRUE)
plot_height <- max(5, 1 + 0.3 * nrow(plot_data))
cat("# Saving lollipop plot to:", OUTPUT_FILE, "\n")
ggplot2::ggsave(
  filename = OUTPUT_FILE,
  plot = plot,
  width = 9,
  height = plot_height,
  units = "in",
  device = "pdf"
)
cat("# Saving lollipop plot to:", PNG_FILE, "\n")
ggplot2::ggsave(
  filename = PNG_FILE,
  plot = plot,
  width = 9,
  height = plot_height,
  units = "in",
  dpi = PNG_DPI,
  device = "png"
)
