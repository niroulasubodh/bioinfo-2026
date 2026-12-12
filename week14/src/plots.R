#!/usr/bin/env Rscript
# Usage: Rscript src/plots.R [results/deseq2.rds] [output_directory]
for (package in c("DESeq2", "ggplot2", "pheatmap")) {
  if (!requireNamespace(package, quietly = TRUE)) {
    stop(package, " is required. Run: make install", call. = FALSE)
  }
}
suppressPackageStartupMessages(library(DESeq2))
args <- commandArgs(trailingOnly = TRUE)
input <- if (length(args) >= 1L) args[1] else "results/deseq2.rds"
out_dir <- if (length(args) >= 2L) args[2] else "plots"
analysis <- readRDS(input)
vsd <- analysis$vsd
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

annotation_columns <- intersect(c("group", "celltype"), names(colData(vsd)))
pca <- plotPCA(vsd, intgroup = annotation_columns, returnData = TRUE)
variance <- round(100 * attr(pca, "percentVar"), 1)
p <- ggplot2::ggplot(pca, ggplot2::aes(PC1, PC2, color = group)) +
  ggplot2::geom_point(size = 4) +
  ggplot2::geom_text(ggplot2::aes(label = name), vjust = -0.8, size = 3,
                     show.legend = FALSE) +
  ggplot2::labs(title = "PCA (variance-stabilized counts)",
                x = paste0("PC1: ", variance[1], "% variance"),
                y = paste0("PC2: ", variance[2], "% variance")) +
  ggplot2::theme_bw(base_size = 12)
if ("celltype" %in% annotation_columns) p <- p + ggplot2::aes(shape = celltype)
ggplot2::ggsave(file.path(out_dir, "pca.png"), p, width = 10, height = 7)

mat <- assay(vsd)
annotation <- as.data.frame(colData(vsd)[, annotation_columns, drop = FALSE])
distances <- dist(t(mat))
distance_matrix <- as.matrix(distances)
sample_clustering <- hclust(distances)
pheatmap::pheatmap(distance_matrix,
                   annotation_col = annotation, annotation_row = annotation,
                   cluster_rows = sample_clustering, cluster_cols = sample_clustering,
                   main = "Sample distances (VST)",
                   filename = file.path(out_dir, "sample_distance_heatmap.png"),
                   width = 10, height = 9)

# Show the 50 most variable genes, scaled within each gene for visualization.
gene_variance <- apply(mat, 1, var)
top <- head(order(gene_variance, decreasing = TRUE), 50)
top <- top[gene_variance[top] > 0]
if (length(top) < 2L) stop("At least two variable genes are needed for the heatmap.")
labels <- analysis$results$name[match(rownames(mat)[top], analysis$results$id)]
missing_labels <- is.na(labels) | labels == ""
labels[missing_labels] <- rownames(mat)[top][missing_labels]
pheatmap::pheatmap(mat[top, , drop = FALSE], scale = "row",
                   labels_row = make.unique(labels), annotation_col = annotation,
                   main = "Top 50 variable genes (row z-scores)", fontsize_row = 7,
                   filename = file.path(out_dir, "top_variable_genes_heatmap.png"),
                   width = 10, height = 12)
message("Saved PCA and heatmaps to ", out_dir)
