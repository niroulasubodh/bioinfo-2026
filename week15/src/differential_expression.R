# Paired Dex versus Ctrl analysis. Positive log2 fold changes indicate higher
# expression in Dex. DE genes: BH-adjusted p < FDR and |log2FC| >= LFC.
suppressPackageStartupMessages(library(DESeq2))
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 5L) stop("Usage: differential_expression.R counts design output FDR LFC")
out <- args[3]
alpha <- as.numeric(args[4])
lfc <- as.numeric(args[5])
if (!is.finite(alpha) || alpha <= 0 || alpha >= 1 || !is.finite(lfc) || lfc < 0) {
  stop("FDR must be between 0 and 1; LFC must be nonnegative")
}
dir.create(out, recursive = TRUE, showWarnings = FALSE)
design <- read.csv(args[2], check.names = FALSE, stringsAsFactors = FALSE)
raw <- read.csv(args[1], check.names = FALSE, stringsAsFactors = FALSE)
stopifnot(all(c("sample", "group", "celltype") %in% names(design)),
          all(c("id", "name") %in% names(raw)))
if (anyNA(design[, c("sample", "group", "celltype")]) ||
    anyDuplicated(design$sample) || anyDuplicated(raw$id) || anyNA(raw$id)) {
  stop("Missing metadata or missing/duplicate sample or gene IDs")
}
if (!setequal(setdiff(names(raw), c("id", "name")), design$sample)) {
  stop("Count columns must match the sample column in the design")
}
if (!setequal(design$group, c("Ctrl", "Dex"))) stop("Expected Ctrl and Dex groups")
counts <- as.matrix(raw[, design$sample, drop = FALSE])
if (!is.numeric(counts) || anyNA(counts) || any(!is.finite(counts)) ||
    any(counts < 0) || any(counts != round(counts)) || any(counts > .Machine$integer.max)) {
  stop("Counts must be nonnegative integers within R's integer range")
}
storage.mode(counts) <- "integer"
rownames(counts) <- raw$id
rownames(design) <- design$sample
design$group <- factor(design$group, levels = c("Ctrl", "Dex"))
design$celltype <- factor(design$celltype)
if (any(table(design$celltype, design$group) != 1L)) {
  stop("Expected one Ctrl and one Dex sample for each cell type")
}
# Remove very low counts before testing; retain genes with >=10 counts in
# at least as many samples as the smaller treatment group.
keep <- rowSums(counts >= 10L) >= min(table(design$group))
if (!any(keep)) stop("No genes pass the count filter")
dds <- DESeqDataSetFromMatrix(counts[keep, , drop = FALSE], design,
                             design = ~ celltype + group)
dds <- DESeq(dds)
res <- results(dds, contrast = c("group", "Dex", "Ctrl"), alpha = alpha)
tab <- data.frame(id = rownames(res), as.data.frame(res), row.names = NULL)
tab$ensembl <- sub("\\.[0-9]+$", "", tab$id)
tab$name <- raw$name[match(tab$id, raw$id)]
tab$significant <- !is.na(tab$padj) & tab$padj < alpha &
  abs(tab$log2FoldChange) >= lfc
tab <- tab[order(tab$padj, na.last = TRUE), ]
write.csv(tab, file.path(out, "differential_expression.csv"), row.names = FALSE)
write.csv(tab[tab$significant, ], file.path(out, "de_genes.csv"), row.names = FALSE)
write.csv(data.frame(id = rownames(dds), counts(dds, normalized = TRUE),
                     check.names = FALSE),
          file.path(out, "normalized_counts.csv"), row.names = FALSE)
saveRDS(list(dds = dds, table = tab, alpha = alpha, lfc = lfc),
        file.path(out, "de.rds"))
capture.output(summary(res), file = file.path(out, "de_summary.txt"))
capture.output(sessionInfo(), file = file.path(out, "de_session_info.txt"))
