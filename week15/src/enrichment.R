# GO Biological Process overrepresentation with a tested-gene background.
# Map version-stripped Ensembl IDs to Entrez IDs, deduplicating mapped IDs.
suppressPackageStartupMessages({
  library(clusterProfiler)
  library(org.Hs.eg.db)
})
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Usage: enrichment.R output_directory")
out <- args[1]
de <- readRDS(file.path(out, "de.rds"))
tab <- de$table
# Non-NA padj excludes genes removed by independent filtering or outlier tests.
tested <- tab[!is.na(tab$padj), ]
if (!nrow(tested)) stop("No genes have an adjusted p-value")
mapping <- AnnotationDbi::select(org.Hs.eg.db, keys = unique(tested$ensembl),
                                keytype = "ENSEMBL", columns = "ENTREZID")
mapping <- unique(mapping[!is.na(mapping$ENTREZID), ])
write.csv(mapping, file.path(out, "gene_id_mapping.csv"), row.names = FALSE)
map_ids <- function(ids) unique(mapping$ENTREZID[mapping$ENSEMBL %in% ids])
universe <- map_ids(tested$ensembl)
if (!length(universe)) stop("No tested genes mapped to Entrez IDs")
sets <- list(
  all = tested$ensembl[tested$significant],
  up = tested$ensembl[tested$significant & tested$log2FoldChange > 0],
  down = tested$ensembl[tested$significant & tested$log2FoldChange < 0]
)
empty <- data.frame(ID = character(), Description = character(),
                    GeneRatio = character(), BgRatio = character(),
                    pvalue = numeric(), p.adjust = numeric(),
                    qvalue = numeric(), geneID = character(), Count = integer())
enrichment <- list()
stats <- list()
for (label in names(sets)) {
  genes <- intersect(map_ids(sets[[label]]), universe)
  stats[[label]] <- data.frame(set = label, input_ensembl = length(unique(sets[[label]])),
                               mapped_entrez = length(genes), background_entrez = length(universe))
  result <- NULL
  if (length(genes)) {
    # Keep all tested terms in the CSV; apply BH FDR explicitly for plotting.
    result <- enrichGO(gene = genes, universe = universe, OrgDb = org.Hs.eg.db,
                       keyType = "ENTREZID", ont = "BP", pAdjustMethod = "BH",
                       pvalueCutoff = 1, qvalueCutoff = 1,
                       minGSSize = 10, maxGSSize = 500, readable = TRUE)
  }
  table <- if (is.null(result)) empty else as.data.frame(result)
  if (!nrow(table)) table <- empty
  table <- table[order(table$p.adjust, na.last = TRUE), , drop = FALSE]
  enrichment[[label]] <- table
  write.csv(table, file.path(out, paste0("go_bp_", label, ".csv")), row.names = FALSE)
  write.csv(table[!is.na(table$p.adjust) & table$p.adjust < de$alpha, , drop = FALSE],
            file.path(out, paste0("go_bp_", label, "_significant.csv")), row.names = FALSE)
}
write.csv(do.call(rbind, stats), file.path(out, "mapping_summary.csv"), row.names = FALSE)
saveRDS(enrichment, file.path(out, "enrichment.rds"))
capture.output(sessionInfo(), file = file.path(out, "enrichment_session_info.txt"))
