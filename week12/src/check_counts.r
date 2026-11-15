# Independently check matrix counts against Salmon and report genes identified in Week 11.
# Sample design and group assignments.
DESIGN_FILE = "design.csv"
# Original Salmon outputs.
COUNT_DIR = "counts"
# Generated count matrices.
TRANSCRIPT_FILE = "results/transcript_counts.csv"
GENE_FILE = "results/transcripts_as_genes.csv"
# Genes previously inspected in IGV.
GENES = c("RPL3", "LINC01422", "PRAME", "RBX1")
# Per-sample counts and group means for the selected genes.
OUTPUT_FILE = "results/previous_observations.csv"

message("# Loading matrices for independent verification")
design <- read.csv(DESIGN_FILE, stringsAsFactors = FALSE)
tx <- read.csv(TRANSCRIPT_FILE, check.names = FALSE)
genes <- read.csv(GENE_FILE, check.names = FALSE)
for (sample in design$sample) {
    message("# Checking original Salmon counts and gene sums for: ", sample)
    raw <- read.delim(file.path(COUNT_DIR, sample, "quant.sf"))
    stopifnot(isTRUE(all.equal(tx[[sample]], raw$NumReads[match(tx$transcript, raw$Name)])))
    sums <- tapply(tx[[sample]], tx$gene, sum)
    stopifnot(isTRUE(all.equal(genes[[sample]], as.numeric(sums[genes$gene]))))
}
message("# Comparing genes from the previous IGV observations")
selected <- genes[genes$name %in% GENES, , drop = FALSE]
for (group in unique(design$group)) {
    samples <- design$sample[design$group == group]
    selected[[paste0(group, "_mean")]] <- rowMeans(selected[samples])
}
message("# Saving previous-observation comparison to: ", OUTPUT_FILE)
write.csv(selected, OUTPUT_FILE, row.names = FALSE)
print(selected, row.names = FALSE)
message("# All matrix counts match original Salmon outputs and independent gene sums")
