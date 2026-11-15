# Sum annotated transcript estimated counts by stable gene ID, preserving sample order.
# Annotated transcript count matrix.
INPUT_FILE = "results/transcript_counts.csv"
# Sample design defining count columns and their order.
DESIGN_FILE = "design.csv"
# Gene count matrix obtained from transcript counts.
OUTPUT_FILE = "results/transcripts_as_genes.csv"

message("# Loading transcript counts from: ", INPUT_FILE)
transcripts <- read.csv(INPUT_FILE, check.names = FALSE, stringsAsFactors = FALSE)
design <- read.csv(DESIGN_FILE, check.names = FALSE, stringsAsFactors = FALSE)
samples <- design$sample
if (is.null(samples) || !length(samples) || anyNA(samples) || any(!nzchar(samples)) ||
    anyDuplicated(samples) || !all(c("transcript", "gene", "name", samples) %in% names(transcripts))) {
    stop("Invalid design or missing transcript matrix columns")
}
if (!nrow(transcripts) || anyNA(transcripts[c("transcript", "gene", "name")]) ||
    anyDuplicated(transcripts$transcript)) stop("Invalid transcript annotations")
values <- transcripts[samples]
if (!all(vapply(values, is.numeric, logical(1))) ||
    any(!is.finite(as.matrix(values))) || any(as.matrix(values) < 0)) stop("Invalid counts")
annotation <- unique(transcripts[c("gene", "name")])
if (anyDuplicated(annotation$gene)) stop("Conflicting gene names for a gene ID")

message("# Summing transcript counts by gene ID")
gene_counts <- rowsum(as.matrix(values), transcripts$gene, reorder = FALSE)
annotation <- annotation[match(rownames(gene_counts), annotation$gene), , drop = FALSE]
output <- cbind(annotation, as.data.frame(gene_counts, check.names = FALSE))
if (!isTRUE(all.equal(unname(colSums(gene_counts)), unname(colSums(values)), tolerance = 1e-10))) {
    stop("Gene aggregation did not preserve sample totals")
}
message("# Saving gene count matrix to: ", OUTPUT_FILE)
dir.create(dirname(OUTPUT_FILE), recursive = TRUE, showWarnings = FALSE)
write.csv(output, OUTPUT_FILE, row.names = FALSE)
message("# Completed: ", nrow(output), " genes; sample totals preserved")
