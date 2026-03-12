# =============================================================================
# List available rule sets (standards and versions)
#
# =============================================================================

project_folder <- normalizePath(file.path(dirname(sys.frame(1)$ofile), "..", ".."),
                                mustWork = FALSE)
source(file.path(project_folder, "inst", "examples", "config.R"))

# --- List rule sets ---
rule_sets <- core_list_rule_sets()
cat("Available rule sets:\n")
print(rule_sets, n = Inf)

# --- Save to JSON ---
jsonlite::write_json(rule_sets, file.path(project_folder, "json", "core_rule_sets.json"),
                     auto_unbox = TRUE)
cat("\nSaved to json/core_rule_sets.json\n")
