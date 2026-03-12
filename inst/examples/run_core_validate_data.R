# =============================================================================
# Validate SDTM XPT data — Full validation
#
# Validates all XPT datasets in the testdata/sdtm directory against
# SDTM-IG 3.3 using all available rules.
#
# =============================================================================

project_folder <- normalizePath(file.path(dirname(sys.frame(1)$ofile), "..", ".."),
                                mustWork = FALSE)
source(file.path(project_folder, "inst", "examples", "config.R"))

# --- Validate all SDTM datasets ---
result <- core_validate(
  data          = file.path(project_folder, "testdata", "sdtm"),
  standard      = "sdtmig",
  version       = "3.3",
  output        = file.path(project_folder, "reports", "CORE-Report-sdtm"),
  output_format = c("JSON", "XLSX"),
  define_xml_path = file.path(project_folder, "testdata", "sdtm", "define.xml"),
  progress      = "bar"
)

print(result)
