# ============================================================================
# Python Connection Layer
# Manages reticulate connection to cdisc-rules-engine
# ============================================================================

# Package-level environment to store Python module references
.core_env <- new.env(parent = emptyenv())

#' Configure the CDISC CORE Engine
#'
#' Sets up the Python environment and imports the CDISC Rules Engine.
#' Must be called once before using any validation functions, or will
#' be called automatically on first use.
#'
#' @param engine_path Path to the cdisc-rules-engine installation directory.
#'   If NULL, will check the `CORE_PATH` environment variable.
#' @param python Path to Python executable. If NULL, uses reticulate's default.
#'
#' @return Invisibly returns TRUE on success.
#' @export
#'
#' @examples
#' \dontrun{
#' core_setup("/path/to/cdisc-rules-engine")
#' }
core_setup <- function(engine_path = NULL, python = NULL) {

  # Resolve engine path
  engine_path <- engine_path %||% Sys.getenv("CORE_PATH", unset = NA)
  if (is.na(engine_path) || engine_path == "") {
    abort(c(
      "CORE engine path not found.",
      "i" = "Provide `engine_path` argument or set the CORE_PATH environment variable.",
      "i" = 'Example: core_setup("/path/to/cdisc-rules-engine")'
    ))
  }

  if (!dir.exists(engine_path)) {
    abort(c(
      paste0("CORE engine path does not exist: ", engine_path),
      "i" = "Make sure the path points to a cloned cdisc-rules-engine repo."
    ))
  }
  engine_path <- normalizePath(engine_path, mustWork = TRUE)

  # Validate the engine directory
  core_py <- file.path(engine_path, "core.py")
  if (!file.exists(core_py)) {
    abort(c(
      paste0("Invalid engine path: ", engine_path),
      "x" = "Could not find core.py in the specified directory.",
      "i" = "Make sure this points to a cloned cdisc-rules-engine repo."
    ))
  }

  cache_dir <- file.path(engine_path, "resources", "cache")
  if (!dir.exists(cache_dir)) {
    abort(c(
      "Cache directory not found.",
      "x" = paste0("Expected: ", cache_dir),
      "i" = "Run `core_update_cache()` first, or check the engine installation."
    ))
  }

  # Configure Python
  if (!is.null(python)) {
    reticulate::use_python(python, required = TRUE)
  }

  # Add engine to Python path
  sys <- reticulate::import("sys")
  os <- reticulate::import("os")

  # Add engine path at the front of sys.path
  if (!engine_path %in% sys$path) {
    sys$path <- c(engine_path, sys$path)
  }

  # Set working directory to engine path (needed for relative paths)
  os$chdir(engine_path)

  # Set CORE_PATH environment variable for child processes
  os$environ$`__setitem__`("CORE_PATH", engine_path)

  # Import core Python modules
  tryCatch({
    .core_env$version_mod <- reticulate::import("version")
    .core_env$config_mod  <- reticulate::import("cdisc_rules_engine.config")
    .core_env$enums       <- list(
      DataFormatTypes = reticulate::import(
        "cdisc_rules_engine.enums.dataformat_types"
      )$DataFormatTypes,
      DefaultFilePaths = reticulate::import(
        "cdisc_rules_engine.enums.default_file_paths"
      )$DefaultFilePaths,
      ReportTypes = reticulate::import(
        "cdisc_rules_engine.enums.report_types"
      )$ReportTypes,
      ProgressParameterOptions = reticulate::import(
        "cdisc_rules_engine.enums.progress_parameter_options"
      )$ProgressParameterOptions
    )
    .core_env$models <- list(
      Validation_args = reticulate::import(
        "cdisc_rules_engine.models.validation_args"
      )$Validation_args,
      ExternalDictionariesContainer = reticulate::import(
        "cdisc_rules_engine.models.external_dictionaries_container"
      )$ExternalDictionariesContainer,
      DictionaryTypes = reticulate::import(
        "cdisc_rules_engine.models.external_dictionaries_container"
      )$DictionaryTypes
    )
    .core_env$services <- list(
      CachePopulator = reticulate::import(
        "cdisc_rules_engine.services.cache.cache_populator_service"
      )$CachePopulator,
      CacheServiceFactory = reticulate::import(
        "cdisc_rules_engine.services.cache.cache_service_factory"
      )$CacheServiceFactory,
      CDISCLibraryService = reticulate::import(
        "cdisc_rules_engine.services.cdisc_library_service"
      )$CDISCLibraryService
    )
    .core_env$utils <- reticulate::import(
      "cdisc_rules_engine.utilities.utils"
    )
    .core_env$scripts <- list(
      run_validation = reticulate::import("scripts.run_validation")$run_validation,
      list_dataset_metadata = reticulate::import(
        "scripts.list_dataset_metadata_handler"
      )$list_dataset_metadata_handler
    )
  },
  error = function(e) {
    abort(c(
      "Failed to import CORE engine Python modules.",
      "x" = conditionMessage(e),
      "i" = "Make sure all Python dependencies are installed:",
      "i" = "  pip install -r requirements.txt"
    ))
  })

  # Store config
  .core_env$engine_path <- engine_path
  .core_env$cache_path  <- cache_dir
  .core_env$initialized <- TRUE

  core_ver <- .core_env$version_mod$`__version__`
  cli_alert_success("CDISC CORE Engine v{core_ver} initialized")
  cli_alert_info("Engine path: {engine_path}")
  cli_alert_info("Cache path: {cache_dir}")

  n_cache <- length(list.files(cache_dir, pattern = "\\.pkl$"))
  cli_alert_info("Cache contains {n_cache} files")

  invisible(TRUE)
}


#' Check if CORE engine is initialized
#'
#' @return TRUE if initialized, FALSE otherwise.
#' @keywords internal
core_is_initialized <- function() {
  isTRUE(.core_env$initialized)
}


#' Ensure CORE engine is initialized
#'
#' Checks if the engine is initialized and tries auto-init from
#' CORE_PATH env var if not. Throws an error if it cannot be initialized.
#'
#' @return Invisibly returns TRUE.
#' @keywords internal
ensure_core <- function() {
  if (!core_is_initialized()) {
    # Try auto-init from environment variable
    core_path <- Sys.getenv("CORE_PATH", unset = NA)
    if (!is.na(core_path) && core_path != "") {
      cli_alert_info("Auto-initializing CORE from CORE_PATH environment variable...")
      core_setup(core_path)
    } else {
      abort(c(
        "CORE engine not initialized.",
        "i" = "Run `core_setup(\"/path/to/cdisc-rules-engine\")` first.",
        "i" = "Or set the CORE_PATH environment variable."
      ))
    }
  }
  invisible(TRUE)
}


#' Get CORE Engine Version
#'
#' Returns the version of the connected CDISC Rules Engine.
#'
#' @return Character string with version number.
#' @export
#'
#' @examples
#' \dontrun{
#' core_version()
#' }
core_version <- function() {
  ensure_core()
  .core_env$version_mod$`__version__`
}
