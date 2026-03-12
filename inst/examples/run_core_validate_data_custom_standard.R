# =============================================================================
# Validate with custom standard
#
# Validates datasets using a custom standard and custom rules.
#
# =============================================================================

project_folder <- normalizePath(file.path(dirname(sys.frame(1)$ofile), "..", ".."),
                                mustWork = FALSE)
source(file.path(project_folder, "inst", "examples", "config.R"))

# --- Validate with custom standard ---
# Note: Custom rules and standards must be added to the cache first.
# See core_update_cache() with local_rules parameter.

result <- core_validate(
  data            = file.path(project_folder, "testdata", "sdtm"),
  standard        = "mycustom",
  version         = "1.0",
  custom_standard = TRUE,
  output          = file.path(project_folder, "reports", "CORE-Report-custom"),
  output_format   = c("JSON", "XLSX"),
  define_xml_path = file.path(project_folder, "testdata", "sdtm", "define.xml"),
  progress        = "bar"
)

print(result)
