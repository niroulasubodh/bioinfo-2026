# Combine Salmon estimated transcript counts and annotate them with the matching GTF.
# Sample design, in the required output column order.
DESIGN_FILE = "design.csv"
# Directory containing one Salmon quant.sf per sample.
COUNT_DIR = "counts"
# Annotation matching the quantified transcript reference.
GTF_FILE = "gtf/chr22.gtf"
# Annotated transcript count matrix.
OUTPUT_FILE = "results/transcript_counts.csv"

message("# Loading sample design from: ", DESIGN_FILE)
design <- read.csv(DESIGN_FILE, stringsAsFactors = FALSE, check.names = FALSE)
if (!"sample" %in% names(design) || !nrow(design) ||
    anyNA(design$sample) || any(!nzchar(design$sample)) || anyDuplicated(design$sample)) {
    stop("Design must contain unique, nonempty sample names")
}
if (any(design$sample %in% c("transcript", "gene", "name"))) stop("Reserved sample name")

message("# Loading transcript annotations from: ", GTF_FILE)
gtf <- read.delim(GTF_FILE, header = FALSE, sep = "\t", quote = "",
                  comment.char = "#", stringsAsFactors = FALSE)
gtf <- gtf[gtf[[3]] == "transcript", , drop = FALSE]
attribute <- function(text, key) {
    pattern <- paste0('(?:^|;)[[:space:]]*', key, ' "([^"]+)"')
    matches <- regexec(pattern, text, perl = TRUE)
    vapply(regmatches(text, matches), function(x) if (length(x) > 1) x[2] else NA_character_, "")
}
annotation <- unique(data.frame(transcript = attribute(gtf[[9]], "transcript_id"),
                               gene = attribute(gtf[[9]], "gene_id"),
                               name = attribute(gtf[[9]], "gene_name")))
if (!nrow(annotation) || anyNA(annotation) || anyDuplicated(annotation$transcript)) {
    stop("GTF must provide one unambiguous gene ID and gene name per transcript")
}

counts <- NULL
for (sample in design$sample) {
    path <- file.path(COUNT_DIR, sample, "quant.sf")
    message("# Loading estimated counts from: ", path)
    quant <- read.delim(path, check.names = FALSE, stringsAsFactors = FALSE)
    if (!all(c("Name", "NumReads") %in% names(quant))) stop("Missing Salmon columns: ", path)
    if (!nrow(quant) || anyNA(quant$Name) || anyDuplicated(quant$Name) ||
        !is.numeric(quant$NumReads) || any(!is.finite(quant$NumReads)) || any(quant$NumReads < 0)) {
        stop("Invalid transcript IDs or counts: ", path)
    }
    if (is.null(counts)) {
        ids <- quant$Name
        mapping <- match(ids, annotation$transcript)
        if (anyNA(mapping)) stop("Some Salmon transcript IDs do not match the GTF exactly")
        counts <- annotation[mapping, , drop = FALSE]
    }
    if (!setequal(ids, quant$Name)) stop("Transcript sets differ between samples")
    counts[[sample]] <- quant$NumReads[match(ids, quant$Name)]
}
message("# Saving transcript count matrix to: ", OUTPUT_FILE)
dir.create(dirname(OUTPUT_FILE), recursive = TRUE, showWarnings = FALSE)
write.csv(counts, OUTPUT_FILE, row.names = FALSE)
message("# Completed: ", nrow(counts), " transcripts, ", nrow(design), " samples")
