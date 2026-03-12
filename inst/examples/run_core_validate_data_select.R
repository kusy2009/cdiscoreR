# =============================================================================
# Validate SDTM data — Selected datasets and rules
#
# Validates selected dataset files with specific rule IDs.
#
# =============================================================================

project_folder <- normalizePath(file.path(dirname(sys.frame(1)$ofile), "..", ".."),
                                mustWork = FALSE)
source(file.path(project_folder, "inst", "examples", "config.R"))

# --- Validate selected datasets with specific rules ---
result <- core_validate(
  dataset_path  = c(
    file.path(project_folder, "testdata", "sdtm", "dm.xpt"),
    file.path(project_folder, "testdata", "sdtm", "ae.xpt")
  ),
  standard      = "sdtmig",
  version       = "3.3",
  rules         = c("CORE-000006", "CORE-000007", "CORE-000012",
                     "CORE-000013", "CORE-000019", "CORE-000266",
                     "CORE-000356"),
  output        = file.path(project_folder, "reports", "CORE-Report-select"),
  output_format = c("JSON", "XLSX"),
  define_xml_path = file.path(project_folder, "testdata", "sdtm", "define.xml"),
  progress      = "bar"
)

print(result)
