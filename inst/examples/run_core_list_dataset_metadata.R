# =============================================================================
# List dataset metadata
#
# =============================================================================

project_folder <- normalizePath(file.path(dirname(sys.frame(1)$ofile), "..", ".."),
                                mustWork = FALSE)
source(file.path(project_folder, "inst", "examples", "config.R"))

# --- List metadata for XPT datasets ---
xpt_files <- c(
  file.path(project_folder, "testdata", "sdtm", "dm.xpt"),
  file.path(project_folder, "testdata", "sdtm", "ae.xpt"),
  file.path(project_folder, "testdata", "sdtm", "ex.xpt"),
  file.path(project_folder, "testdata", "sdtm", "lb.xpt")
)

meta <- core_list_dataset_metadata(xpt_files)
cat("Dataset metadata:\n")
print(meta)

# --- Save to JSON ---
jsonlite::write_json(meta, file.path(project_folder, "json", "core_dataset_metadata_xpt.json"),
                     auto_unbox = TRUE)
cat("\nSaved to json/core_dataset_metadata_xpt.json\n")
