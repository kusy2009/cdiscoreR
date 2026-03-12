# ============================================================================
# Cache Management Functions
# Update, inspect, and manage the CORE rules cache
# ============================================================================

#' Update the CORE Rules Cache
#'
#' Downloads and updates the rules cache from the CDISC Library.
#' Requires a valid CDISC Library API key.
#'
#' @param apikey CDISC Library API key. If NULL, reads from
#'   `CDISC_LIBRARY_API_KEY` environment variable.
#' @param cache_path Path to cache directory. Default uses engine's cache.
#'
#' @return Invisibly returns TRUE on success.
#' @export
#'
#' @examples
#' \dontrun{
#' core_update_cache(apikey = "your-api-key")
#' }
core_update_cache <- function(apikey = NULL, cache_path = NULL) {
  ensure_core()

  apikey <- apikey %||% Sys.getenv("CDISC_LIBRARY_API_KEY", unset = NA)
  if (is.na(apikey) || apikey == "") {
    abort(c(
      "CDISC Library API key not found.",
      "i" = "Provide `apikey` argument or set CDISC_LIBRARY_API_KEY environment variable.",
      "i" = "Get an API key at: https://library.cdisc.org/"
    ))
  }

  cache_path <- cache_path %||% .core_env$cache_path

  config  <- .core_env$config_mod$config
  asyncio <- reticulate::import("asyncio")

  cache <- .core_env$services$CacheServiceFactory(config)$get_cache_service()
  library_service <- .core_env$services$CDISCLibraryService(
    apikey, cache, raise_on_error = FALSE
  )

  cache_populator <- .core_env$services$CachePopulator(
    cache, library_service,
    "",   # custom_rules_directory
    "",   # custom_rule
    "",   # remove_custom_rules
    "",   # update_custom_rule
    "",   # custom_standard
    "",   # custom_standard_encoding
    "",   # remove_custom_standard
    cache_path,
    rules_only = FALSE
  )

  cli_alert_info("Updating CORE rules cache... (this may take several minutes)")
  tryCatch({
    asyncio$run(cache_populator$update_cache())
  },
  error = function(e) {
    abort(c(
      "Cache update failed.",
      "x" = conditionMessage(e)
    ))
  })

  n_cache <- length(list.files(cache_path, pattern = "\\.pkl$"))
  cli_alert_success("Cache updated successfully ({n_cache} files)")
  invisible(TRUE)
}


#' List Available Rule Sets
#'
#' Returns all standards and versions for which rules are available in the cache.
#'
#' @param cache_path Path to cache directory. Default uses engine's cache.
#' @param custom If TRUE, list custom rule sets. Default FALSE.
#'
#' @return A tibble with columns `standard`, `version`, and optionally
#'   `substandard`.
#' @export
#'
#' @examples
#' \dontrun{
#' core_list_rule_sets()
#' }
core_list_rule_sets <- function(cache_path = NULL, custom = FALSE) {
  ensure_core()

  cache_path <- cache_path %||% .core_env$cache_path
  pickle <- reticulate::import("pickle")

  rules_file <- if (custom) "custom_rules_dictionary.pkl" else "rules_dictionary.pkl"
  rules_path <- file.path(cache_path, rules_file)

  if (!file.exists(rules_path)) {
    abort(c(
      paste0("Rules file not found: ", rules_path),
      "i" = "Run `core_update_cache()` to populate the cache."
    ))
  }

  # Read the pickle file via Python
  py_builtins <- reticulate::import_builtins()
  f <- py_builtins$open(rules_path, "rb")
  rules_data <- pickle$load(f)
  f$close()

  # Parse keys like "sdtmig/3-4" or "sdtmig/3-4/substandard"
  keys <- names(reticulate::py_to_r(rules_data))
  keys <- keys[grepl("/", keys)]

  if (length(keys) == 0) {
    return(tibble::tibble(standard = character(0), version = character(0),
                          substandard = character(0)))
  }

  parts <- strsplit(keys, "/")
  tibble::tibble(
    standard    = vapply(parts, `[`, character(1), 1),
    version     = vapply(parts, `[`, character(1), 2),
    substandard = vapply(parts, function(p) if (length(p) > 2) p[3] else NA_character_,
                         character(1))
  ) |>
    dplyr::distinct() |>
    dplyr::arrange(.data$standard, .data$version)
}


#' List Available Rules
#'
#' Returns rules available in the cache for a given standard and version.
#'
#' @param standard CDISC standard (e.g., `"sdtmig"`, `"adamig"`).
#' @param version Standard version (e.g., `"3-4"`, `"1-3"`).
#' @param substandard Optional substandard.
#' @param cache_path Path to cache directory.
#' @param custom If TRUE, list custom rules. Default FALSE.
#'
#' @return A tibble with rule details (core_id, description, rule_type,
#'   sensitivity, etc.).
#' @export
#'
#' @examples
#' \dontrun{
#' rules <- core_list_rules("sdtmig", "3-4")
#' rules |> dplyr::filter(grepl("DM", domains_include))
#' }
core_list_rules <- function(standard, version, substandard = NULL,
                            cache_path = NULL, custom = FALSE) {
  ensure_core()

  cache_path <- cache_path %||% .core_env$cache_path
  pickle <- reticulate::import("pickle")

  # Load rules data and dictionary
  rules_file <- if (custom) "custom_rules.pkl" else "rules.pkl"
  dict_file  <- if (custom) "custom_rules_dictionary.pkl" else "rules_dictionary.pkl"

  rules_data <- .read_pickle(file.path(cache_path, rules_file))
  rules_dict <- .read_pickle(file.path(cache_path, dict_file))

  # Build the cache key
  version_key <- gsub("\\.", "-", version)
  key <- paste(tolower(standard), version_key, sep = "/")
  if (!is.null(substandard) && substandard != "") {
    key <- paste(key, tolower(substandard), sep = "/")
  }

  # Get rule IDs for this standard/version
  rules_dict_r <- reticulate::py_to_r(rules_dict)
  if (!key %in% names(rules_dict_r)) {
    warn(c(
      paste0("No rules found for key: ", key),
      "i" = "Run `core_list_rule_sets()` to see available standards/versions."
    ))
    return(tibble::tibble())
  }

  rule_ids <- rules_dict_r[[key]]
  rules_data_r <- reticulate::py_to_r(rules_data)

  # Extract rule details into a tibble
  rules_list <- lapply(rule_ids, function(rid) {
    r <- rules_data_r[[rid]]
    if (is.null(r)) return(NULL)
    tibble::tibble(
      core_id       = r$core_id %||% rid,
      rule_type     = r$`Rule Type` %||% NA_character_,
      sensitivity   = r$Sensitivity %||% NA_character_,
      executability = r$Executability %||% NA_character_,
      description   = .safe_extract(r, "Description")
    )
  })

  dplyr::bind_rows(rules_list)
}


#' List Controlled Terminology Packages
#'
#' Returns CT packages available in the cache.
#'
#' @param cache_path Path to cache directory.
#' @param subsets Character vector of CT subset types (e.g., `"sdtmct"`).
#'   If NULL, returns all.
#'
#' @return Character vector of CT package names.
#' @export
#'
#' @examples
#' \dontrun{
#' core_list_ct()
#' core_list_ct(subsets = "sdtmct")
#' }
core_list_ct <- function(cache_path = NULL, subsets = NULL) {
  ensure_core()

  cache_path <- cache_path %||% .core_env$cache_path
  files <- list.files(cache_path, pattern = "\\.pkl$")

  ct_files <- files[grepl("ct-", files)]
  ct_names <- tools::file_path_sans_ext(ct_files)

  if (!is.null(subsets)) {
    subsets <- tolower(subsets)
    ct_names <- ct_names[vapply(ct_names, function(nm) {
      prefix <- substr(nm, 1, regexpr("ct-", nm) + 1)
      any(prefix == paste0(subsets, "ct") | prefix == subsets)
    }, logical(1))]
  }

  sort(ct_names)
}


#' List Dataset Metadata
#'
#' Returns metadata (domain, filename, label, size, etc.) for given dataset files.
#'
#' @param dataset_path Character vector of paths to dataset files.
#'
#' @return A tibble with dataset metadata.
#' @export
#'
#' @examples
#' \dontrun{
#' core_list_dataset_metadata(c("dm.xpt", "ae.xpt"))
#' }
core_list_dataset_metadata <- function(dataset_path) {
  ensure_core()

  dataset_path <- normalizePath(dataset_path, mustWork = TRUE)
  result <- .core_env$scripts$list_dataset_metadata(as.list(dataset_path))
  result_r <- reticulate::py_to_r(result)

  if (length(result_r) == 0) {
    return(tibble::tibble())
  }

  dplyr::bind_rows(lapply(result_r, tibble::as_tibble))
}


# ============================================================================
# Internal helpers
# ============================================================================

#' Read a pickle file via Python
#' @keywords internal
.read_pickle <- function(path) {
  if (!file.exists(path)) {
    abort(paste0("Cache file not found: ", path))
  }
  pickle <- reticulate::import("pickle")
  py_builtins <- reticulate::import_builtins()
  f <- py_builtins$open(path, "rb")
  on.exit(f$close(), add = TRUE)
  pickle$load(f)
}


#' Safely extract a field from a nested Python dict
#' @keywords internal
.safe_extract <- function(obj, field) {
  tryCatch(
    as.character(obj[[field]] %||% NA_character_),
    error = function(e) NA_character_
  )
}
