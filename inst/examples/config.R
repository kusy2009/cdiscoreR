# =============================================================================
# Configuration for cdiscoreR example programs
#
# All example programs source this configuration file to set up the
# project folder and initialize the CORE engine.
#
# =============================================================================

# --- Project folder ---
# Update this to point to your local copy of cdiscoreR
project_folder <- normalizePath(file.path(dirname(sys.frame(1)$ofile), "..", ".."),
                                mustWork = FALSE)

# --- Python configuration ---
# If needed, set the Python path for reticulate.
# Uncomment and update the line below to match your environment:
# Sys.setenv(RETICULATE_PYTHON = file.path(project_folder, ".venv/bin/python3"))

# --- Load the package ---
if (requireNamespace("devtools", quietly = TRUE) &&
    file.exists(file.path(project_folder, "DESCRIPTION"))) {
  devtools::load_all(project_folder, quiet = TRUE)
} else {
  library(cdiscoreR)
}

# --- Initialize CORE engine ---
engine_path <- file.path(project_folder, "cdisc-rules-engine")
if (!dir.exists(engine_path)) {
  # Fall back to CORE_PATH environment variable
  engine_path <- Sys.getenv("CORE_PATH", unset = NA)
  if (is.na(engine_path)) {
    stop("CORE engine not found. Clone cdisc-rules-engine into the project folder ",
         "or set the CORE_PATH environment variable.")
  }
}
core_setup(engine_path)

cat("\n")
cat("CORE_VERSION:", core_version(), "\n")
cat("CORE_PATH:   ", engine_path, "\n")
cat("\n")
