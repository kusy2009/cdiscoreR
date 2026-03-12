# =============================================================================
# List available controlled terminology packages
#
# =============================================================================

project_folder <- normalizePath(file.path(dirname(sys.frame(1)$ofile), "..", ".."),
                                mustWork = FALSE)
source(file.path(project_folder, "inst", "examples", "config.R"))

# --- List all CT packages ---
ct <- core_list_ct()
cat("Available CT packages:\n")
print(ct)

# --- List SDTM CT only ---
sdtm_ct <- core_list_ct(subsets = "sdtm")
cat("\nSDTM CT packages:\n")
print(sdtm_ct)

# --- Save to JSON ---
jsonlite::write_json(ct, file.path(project_folder, "json", "core_ct.json"),
                     auto_unbox = TRUE)
cat("\nSaved to json/core_ct.json\n")
