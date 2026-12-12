suppressPackageStartupMessages({
  library(DESeq2)
  library(ggplot2)
})
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Usage: plots.R output_directory")
out <- args[1]
plot_dir <- file.path(out, "plots")
dir.create(plot_dir, recursive = TRUE, showWarnings = FALSE)
de <- readRDS(file.path(out, "de.rds"))
enrichment <- readRDS(file.path(out, "enrichment.rds"))
save_plot <- function(plot, name, width = 9, height = 6) {
  ggsave(file.path(plot_dir, paste0(name, ".png")), plot,
         width = width, height = height, dpi = 300, bg = "white")
  ggsave(file.path(plot_dir, paste0(name, ".pdf")), plot,
         width = width, height = height, bg = "white")
}
# blind=FALSE retains the fitted design when estimating the VST trend.
transformed <- varianceStabilizingTransformation(de$dds, blind = FALSE)
pca <- plotPCA(transformed, intgroup = c("group", "celltype"), returnData = TRUE)
variance <- round(100 * attr(pca, "percentVar"), 1)
p <- ggplot(pca, aes(PC1, PC2, color = group, shape = celltype)) +
  geom_point(size = 4) + theme_bw() +
  labs(title = "Airway samples: variance-stabilized expression",
       x = paste0("PC1 (", variance[1], "%)"),
       y = paste0("PC2 (", variance[2], "%)"), color = "Treatment", shape = "Cell type")
save_plot(p, "pca")
tab <- de$table
tab$status <- ifelse(tab$significant,
                     ifelse(tab$log2FoldChange > 0, "Up", "Down"), "Other")
tab <- tab[!is.na(tab$padj) & is.finite(tab$log2FoldChange), ]
p <- ggplot(tab, aes(log2FoldChange, -log10(pmax(padj, .Machine$double.xmin)), color = status)) +
  geom_point(size = 1, alpha = 0.55) +
  geom_vline(xintercept = c(-de$lfc, de$lfc), linetype = "dashed") +
  geom_hline(yintercept = -log10(de$alpha), linetype = "dashed") +
  scale_color_manual(values = c(Down = "#2166AC", Other = "grey70", Up = "#B2182B")) +
  theme_bw() + labs(title = "Dex versus Ctrl", x = "log2 fold change",
                   y = "-log10(BH adjusted p-value)", color = NULL)
save_plot(p, "volcano")
for (label in names(enrichment)) {
  terms <- enrichment[[label]]
  terms <- terms[!is.na(terms$p.adjust) & terms$p.adjust < de$alpha, , drop = FALSE]
  terms <- head(terms[order(terms$p.adjust), , drop = FALSE], 20)
  title <- paste("GO Biological Process enrichment:", label)
  if (!nrow(terms)) {
    p <- ggplot() + annotate("text", x = 0, y = 0,
                            label = paste("No enriched terms at BH FDR <", de$alpha)) +
      theme_void() + labs(title = title)
  } else {
    terms$ratio <- vapply(strsplit(terms$GeneRatio, "/", fixed = TRUE),
                          function(x) as.numeric(x[1]) / as.numeric(x[2]), numeric(1))
    terms$label <- vapply(terms$Description,
                          function(x) paste(strwrap(x, width = 55), collapse = "\n"), character(1))
    terms$label <- factor(terms$label, levels = rev(unique(terms$label)))
    p <- ggplot(terms, aes(ratio, label, size = Count, color = p.adjust)) +
      geom_point() + scale_color_gradient(low = "#B2182B", high = "#2166AC") +
      theme_bw() + labs(title = title, x = "Gene ratio", y = NULL,
                        size = "Gene count", color = "BH FDR")
  }
  save_plot(p, paste0("go_bp_", label), width = 12,
            height = max(5, 2 + 0.45 * nrow(terms)))
}
