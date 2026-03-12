# =============================================================================
# Update the CORE rules cache
#
# Downloads and updates the rules cache from the CDISC Library.
# Requires a valid CDISC Library API key.
#
# =============================================================================

project_folder <- normalizePath(file.path(dirname(sys.frame(1)$ofile), "..", ".."),
                                mustWork = FALSE)
source(file.path(project_folder, "inst", "examples", "config.R"))

# --- Update cache ---
core_update_cache(
  apikey = Sys.getenv("CDISC_LIBRARY_API_KEY")
)
