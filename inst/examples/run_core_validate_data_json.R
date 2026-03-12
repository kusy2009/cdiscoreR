# =============================================================================
# Validate Dataset-JSON files
#
# Validates JSON format datasets against SDTM-IG 3.3.
#
# =============================================================================

project_folder <- normalizePath(file.path(dirname(sys.frame(1)$ofile), "..", ".."),
                                mustWork = FALSE)
source(file.path(project_folder, "inst", "examples", "config.R"))

# --- Validate Dataset-JSON files ---
# Note: This example requires Dataset-JSON files in testdata/sdtm_json/
# The SAS wrapper includes these; copy them if available.

json_dir <- file.path(project_folder, "testdata", "sdtm_json")
if (!dir.exists(json_dir)) {
  cat("Dataset-JSON test directory not found:", json_dir, "\n")
  cat("Copy JSON datasets to testdata/sdtm_json/ to use this example.\n")
} else {
  result <- core_validate(
    data          = json_dir,
    standard      = "sdtmig",
    version       = "3.3",
    output        = file.path(project_folder, "reports", "CORE-Report-json"),
    output_format = c("JSON", "XLSX"),
    progress      = "bar"
  )
  print(result)
}
