#!/usr/bin/env Rscript
# Usage: Rscript src/deseq.R [counts.csv] [design.csv] [output_directory]
if (!requireNamespace("DESeq2", quietly = TRUE)) {
  stop("DESeq2 is required. Run: make install", call. = FALSE)
}
suppressPackageStartupMessages(library(DESeq2))

args <- commandArgs(trailingOnly = TRUE)
counts_file <- if (length(args) >= 1L) args[1] else "csv/gene_counts.csv"
design_file <- if (length(args) >= 2L) args[2] else "csv/design.csv"
out_dir <- if (length(args) >= 3L) args[3] else "results"

gene_table <- read.csv(counts_file, check.names = FALSE, stringsAsFactors = FALSE)
metadata <- read.csv(design_file, check.names = FALSE, stringsAsFactors = FALSE)
if (!all(c("id", "name") %in% names(gene_table))) {
  stop("Count matrix must contain id and name columns.")
}
if (!all(c("sample", "group") %in% names(metadata))) {
  stop("Design file must contain sample and group columns.")
}
design_columns <- intersect(c("sample", "group", "celltype"), names(metadata))
if (anyNA(metadata[design_columns]) ||
    any(metadata$sample == "") || any(metadata$group == "") ||
    anyDuplicated(metadata$sample)) {
  stop("Design samples must be unique, nonempty, and have complete metadata.")
}
if (anyNA(gene_table$id) || any(gene_table$id == "") || anyDuplicated(gene_table$id)) {
  stop("Gene IDs must be unique and nonempty.")
}
sample_columns <- setdiff(names(gene_table), c("id", "name"))
if (anyDuplicated(names(gene_table)) || !setequal(sample_columns, metadata$sample)) {
  stop("Count sample columns must match the design file's sample column exactly.")
}
# Select and order count columns to match the design rows, excluding annotation.
count_data <- as.matrix(gene_table[, metadata$sample, drop = FALSE])
if (!is.numeric(count_data) || anyNA(count_data) ||
    any(!is.finite(count_data)) || any(count_data < 0) ||
    any(count_data != floor(count_data)) || any(count_data > .Machine$integer.max)) {
  stop("Counts must be finite, nonnegative integers; use raw, unnormalized counts.")
}
storage.mode(count_data) <- "integer"
rownames(count_data) <- gene_table$id
rownames(metadata) <- metadata$sample
group_levels <- unique(metadata$group)
if (length(group_levels) != 2L) {
  stop("Expected exactly two groups for this comparison.")
}
metadata$group <- factor(metadata$group, levels = group_levels)
# The first group in the design is the reference: MRSA compares NaP versus NT.
contrast <- c("group", group_levels[2], group_levels[1])
design_formula <- ~ group
if ("celltype" %in% names(metadata)) {
  metadata$celltype <- factor(metadata$celltype)
  if (nlevels(metadata$celltype) > 1L) design_formula <- ~ celltype + group
}
message("Comparing ", contrast[2], " versus ", contrast[3],
        " using ", deparse(design_formula))

# Account for matched cell types when that column is available (airway data).
dds <- DESeqDataSetFromMatrix(countData = count_data, colData = metadata,
                             design = design_formula)
keep <- rowSums(counts(dds)) >= 10
if (sum(keep) < 2L) stop("Too few genes remain after filtering low counts.")
dds <- DESeq(dds[keep, ])
res <- results(dds, contrast = contrast, alpha = 0.05)
res_table <- data.frame(id = rownames(res),
                       name = gene_table$name[match(rownames(res), gene_table$id)],
                       as.data.frame(res), row.names = NULL)
res_table <- res_table[order(res_table$padj, na.last = TRUE), ]

# The full transformation also works for datasets with fewer than 1,000 genes.
vsd <- varianceStabilizingTransformation(dds, blind = FALSE)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
write.csv(res_table, file.path(out_dir, "deseq2_results.csv"), row.names = FALSE)
write.csv(counts(dds, normalized = TRUE), file.path(out_dir, "normalized_counts.csv"))
write.csv(assay(vsd), file.path(out_dir, "vst_counts.csv"))
capture.output(sessionInfo(), file = file.path(out_dir, "sessionInfo.txt"))
saveRDS(list(dds = dds, vsd = vsd, results = res_table,
             contrast = contrast), file.path(out_dir, "deseq2.rds"))
message("Saved DESeq2 results for ", contrast[2], " versus ", contrast[3], " to ", out_dir)
