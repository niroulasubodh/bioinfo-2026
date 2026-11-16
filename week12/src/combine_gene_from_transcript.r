# Sum transcript counts by common gene name using the available GTF annotation.

# Available transcript matrix (the requested transcript_counts.tsv is absent).
COUNT_FILE = "results/transcript_counts.csv"
# Available annotation (the requested gtf/chr22.gff is absent).
ANNOTATION_FILE = "gtf/chr22.gtf"
# Output tab-separated gene counts.
OUTPUT_FILE = "results/gene_counts.tsv"
# Report transcripts without an unambiguous common gene name.
UNMAPPED_FILE = "results/unmapped_transcripts.tsv"

message("# Loading transcript counts from: ", COUNT_FILE)
counts <- read.csv(COUNT_FILE, check.names = FALSE, stringsAsFactors = FALSE)
if (!"transcript" %in% names(counts) || ncol(counts) < 2 || !nrow(counts)) {
    stop("Expected a transcript column and at least one sample column.")
}
if (anyDuplicated(names(counts)) || anyNA(counts$transcript) ||
    any(!nzchar(counts$transcript)) || anyDuplicated(counts$transcript)) {
    stop("Column names and transcript identifiers must be nonempty and unique.")
}
samples <- setdiff(names(counts), "transcript")
values <- counts[samples]
if (!all(vapply(values, is.numeric, logical(1))) ||
    any(!is.finite(as.matrix(values))) || any(as.matrix(values) < 0)) {
    stop("Sample columns must contain finite, nonnegative numeric counts.")
}

message("# Loading GTF transcript-to-gene-name mappings from: ", ANNOTATION_FILE)
annotation <- read.delim(ANNOTATION_FILE, header = FALSE, sep = "\t",
                         quote = "", comment.char = "#", stringsAsFactors = FALSE)
if (ncol(annotation) != 9) stop("Expected nine GTF columns.")
# Transcript features avoid repeating mappings for every exon.
attributes <- annotation[annotation[[3]] == "transcript", 9]
get_attribute <- function(text, key) {
    pattern <- paste0('(?:^|;)[[:space:]]*', key, ' "([^"]+)"')
    matches <- regmatches(text, regexec(pattern, text, perl = TRUE))
    vapply(matches, function(x) if (length(x) > 1) x[2] else NA_character_, "")
}
mapping <- unique(data.frame(transcript = get_attribute(attributes, "transcript_id"),
                             gene = get_attribute(attributes, "gene_name")))
mapping <- mapping[!is.na(mapping$transcript), , drop = FALSE]
if (!nrow(mapping)) stop("No transcript_id mappings found in the GTF.")
# Never choose arbitrarily between conflicting names for the same transcript.
ambiguous <- unique(mapping$transcript[duplicated(mapping$transcript) |
                                      duplicated(mapping$transcript, fromLast = TRUE)])
gene <- mapping$gene[match(counts$transcript, mapping$transcript)]
unmapped <- is.na(gene) | !nzchar(gene) | counts$transcript %in% ambiguous
report <- data.frame(transcript = counts$transcript[unmapped],
                     reason = ifelse(counts$transcript[unmapped] %in% ambiguous,
                                     "conflicting gene names", "missing gene name or transcript mapping"))
message("# Saving unmapped transcript report to: ", UNMAPPED_FILE)
dir.create(dirname(UNMAPPED_FILE), recursive = TRUE, showWarnings = FALSE)
write.table(report, UNMAPPED_FILE, sep = "\t", quote = FALSE, row.names = FALSE)
if (any(unmapped)) {
    warning(sum(unmapped), " transcripts excluded; see ", UNMAPPED_FILE)
    message("# Excluded count totals: ", paste(samples, colSums(values[unmapped, , drop = FALSE]),
                                              sep = "=", collapse = ", "))
}
if (all(unmapped)) stop("No transcripts mapped to common gene names.")

message("# Summing mapped transcript counts by common gene name")
gene_counts <- rowsum(as.matrix(values[!unmapped, , drop = FALSE]),
                      group = gene[!unmapped], reorder = FALSE)
transcript_ids <- tapply(counts$transcript[!unmapped], gene[!unmapped],
                         function(x) paste(unique(x), collapse = ";"))
output <- data.frame(transcript_id = unname(transcript_ids[rownames(gene_counts)]), gene = rownames(gene_counts),
                     gene_counts, check.names = FALSE)
message("# Saving gene counts to: ", OUTPUT_FILE)
dir.create(dirname(OUTPUT_FILE), recursive = TRUE, showWarnings = FALSE)
write.table(output, OUTPUT_FILE, sep = "\t", quote = FALSE, row.names = FALSE)

message("# Verifying saved gene counts against independent transcript sums")
saved <- read.delim(OUTPUT_FILE, check.names = FALSE, stringsAsFactors = FALSE)
stopifnot(identical(names(saved), c("transcript_id", "gene", samples)))
for (sample in samples) {
    expected <- tapply(counts[[sample]][!unmapped], gene[!unmapped], sum)
    stopifnot(isTRUE(all.equal(saved[[sample]], as.numeric(expected[saved$gene]),
                               tolerance = 1e-10)))
}
stopifnot(isTRUE(all.equal(unname(colSums(saved[samples])),
                           unname(colSums(values[!unmapped, , drop = FALSE])),
                           tolerance = 1e-10)))
message("# Verified: ", nrow(saved), " common gene names, ", length(samples),
        " samples; ", sum(unmapped), " unmapped transcripts")
