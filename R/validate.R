# ============================================================================
# Core Validation Function
# The main workhorse — validates datasets against CDISC rules
# ============================================================================

#' Validate Datasets Against CDISC Rules
#'
#' Runs the CDISC Open Rules Engine (CORE) against one or more datasets
#' and returns validation results as a tidy tibble.
#'
#' @param data Path to a directory containing dataset files (XPT, JSON, NDJSON).
#'   Mutually exclusive with `dataset_path`.
#' @param dataset_path Character vector of paths to individual dataset files.
#'   Mutually exclusive with `data`.
#' @param standard CDISC standard to validate against. One of
#'   `"sdtmig"`, `"adamig"`, `"sendig"`, `"usdm"`.
#' @param version Standard version (e.g., `"3.4"`, `"3-4"`, `"1.3"`).
#' @param output Path for the output report file (without extension).
#'   Defaults to auto-generated timestamped name in tempdir.
#' @param output_format Character vector of output formats: `"JSON"`, `"XLSX"`,
#'   or both. Default `"JSON"`.
#' @param rules Character vector of specific rule IDs to run (e.g.,
#'   `c("CORE-000001", "CORE-000002")`). Default: all rules.
#' @param exclude_rules Character vector of rule IDs to exclude.
#' @param define_xml_path Path to Define-XML file.
#' @param controlled_terminology Character vector of CT packages.
#' @param pool_size Number of parallel processes. Default 10.
#' @param whodrug Path to WHODrug dictionary directory.
#' @param meddra Path to MedDRA dictionary directory.
#' @param loinc Path to LOINC dictionary directory.
#' @param medrt Path to MedRT dictionary directory.
#' @param unii Path to UNII dictionary directory.
#' @param substandard CDISC substandard (for TIG).
#' @param use_case TIG use case (`"INDH"`, `"PROD"`, `"NONCLIN"`, `"ANALYSIS"`).
#' @param raw_report Return raw engine results (JSON only). Default FALSE.
#' @param max_report_rows Max rows per report sheet. Default 10000.
#' @param max_errors_per_rule Max errors per rule. Default `c(0L, FALSE)`.
#' @param encoding File encoding. Default `"utf-8"`.
#' @param cache_path Path to rules cache. Default uses engine's cache.
#' @param report_template Path to Excel report template.
#' @param local_rules Path to directory with local YAML/JSON rules.
#' @param custom_standard Use custom standard from cache. Default FALSE.
#' @param progress Progress display: `"bar"`, `"verbose"`, `"disabled"`.
#'   Default `"disabled"`.
#'
#' @return A tibble with validation results. If `output_format` includes
#'   `"JSON"`, also writes a JSON report file. If `"XLSX"`, writes an
#'   Excel report.
#' @export
#'
#' @examples
#' \dontrun{
#' # Validate a directory of XPT files
#' results <- core_validate(
#'   data = "/path/to/sdtm/",
#'   standard = "sdtmig",
#'   version = "3.4"
#' )
#'
#' # Validate specific files with specific rules
#' results <- core_validate(
#'   dataset_path = c("dm.xpt", "ae.xpt"),
#'   standard = "sdtmig",
#'   version = "3.4",
#'   rules = c("CORE-000006", "CORE-000007")
#' )
#' }
core_validate <- function(
    data = NULL,
    dataset_path = NULL,
    standard,
    version,
    output = NULL,
    output_format = "JSON",
    rules = character(0),
    exclude_rules = character(0),
    define_xml_path = NULL,
    controlled_terminology = character(0),
    pool_size = 10L,
    whodrug = NULL,
    meddra = NULL,
    loinc = NULL,
    medrt = NULL,
    unii = NULL,
    substandard = NULL,
    use_case = NULL,
    raw_report = FALSE,
    max_report_rows = 10000L,
    max_errors_per_rule = c(0L, FALSE),
    encoding = "utf-8",
    cache_path = NULL,
    report_template = NULL,
    local_rules = NULL,
    custom_standard = FALSE,
    progress = "disabled"
) {

  ensure_core()

  # --- Input validation ---
  if (is.null(data) && is.null(dataset_path)) {
    abort("You must provide either `data` (directory) or `dataset_path` (file paths).")
  }
  if (!is.null(data) && !is.null(dataset_path)) {
    abort("`data` and `dataset_path` are mutually exclusive.")
  }

  # Validate paths early (before checking other arguments)
  if (!is.null(data) && !dir.exists(data)) {
    abort(paste0("Data directory does not exist: ", data))
  }
  if (!is.null(dataset_path)) {
    missing_files <- dataset_path[!file.exists(dataset_path)]
    if (length(missing_files) > 0) {
      abort(paste0("Dataset path does not exist: ",
                   paste(missing_files, collapse = ", ")))
    }
  }

  standard <- tolower(standard)
  valid_standards <- c("sdtmig", "adamig", "sendig", "usdm", "tig")
  if (!custom_standard && !standard %in% valid_standards) {
    abort(c(
      paste0("Invalid standard: '", standard, "'"),
      "i" = paste0("Valid standards: ", paste(valid_standards, collapse = ", "))
    ))
  }

  output_format <- toupper(output_format)
  if (!all(output_format %in% c("JSON", "XLSX"))) {
    abort('`output_format` must be "JSON", "XLSX", or both.')
  }

  if (raw_report && !(length(output_format) == 1 && output_format == "JSON")) {
    abort("`raw_report = TRUE` can only be used with `output_format = 'JSON'`.")
  }

  if (length(rules) > 0 && length(exclude_rules) > 0) {
    abort("Cannot use both `rules` and `exclude_rules`.")
  }

  # --- Resolve paths ---
  engine_path <- .core_env$engine_path
  cache_path  <- cache_path %||% .core_env$cache_path

  report_template <- report_template %||% file.path(
    engine_path, "resources", "templates",
    if (standard == "usdm") "usdm-report-template.xlsx" else "report-template.xlsx"
  )

  if (is.null(output)) {
    timestamp <- format(Sys.time(), "%Y-%m-%dT%H-%M-%S")
    output <- file.path(tempdir(), paste0("CORE-Report-", timestamp))
  }

  # Resolve data paths
  if (!is.null(data)) {
    data <- normalizePath(data, mustWork = TRUE)
  }
  if (!is.null(dataset_path)) {
    dataset_path <- normalizePath(dataset_path, mustWork = TRUE)
  }
  if (!is.null(define_xml_path)) {
    define_xml_path <- normalizePath(define_xml_path, mustWork = TRUE)
  }

  # --- Build ExternalDictionariesContainer ---
  # Use DictionaryTypes enum values (lowercase) as keys
  DictionaryTypes <- .core_env$models$DictionaryTypes
  dict_mapping <- reticulate::dict(list(
    unii    = unii %||% "",
    medrt   = medrt %||% "",
    meddra  = meddra %||% "",
    whodrug = whodrug %||% "",
    loinc   = loinc %||% "",
    snomed  = reticulate::dict(list(
      edition  = "",
      version  = "",
      base_url = "https://snowstorm.snomedtools.org/snowstorm/snomed-ct/"
    ))
  ))
  ext_dict <- .core_env$models$ExternalDictionariesContainer(dict_mapping)

  # --- Discover dataset files ---
  py_builtins <- reticulate::import_builtins()
  pathlib     <- reticulate::import("pathlib")

  if (!is.null(data)) {
    # Directory mode — find all valid files
    data_path <- pathlib$Path(data)
    all_files <- reticulate::iterate(data_path$rglob("*"))
    all_files <- vapply(all_files, function(p) as.character(p), character(1))
    all_files <- all_files[file.exists(all_files) & !dir.exists(all_files)]

    valid_ext <- c("xpt", "json", "ndjson", "xlsx", "parquet")
    dataset_paths <- all_files[tolower(tools::file_ext(all_files)) %in% valid_ext]

    if (length(dataset_paths) == 0) {
      abort(c(
        paste0("No valid dataset files found in: ", data),
        "i" = paste0("Supported formats: ", paste(toupper(valid_ext), collapse = ", "))
      ))
    }
    dataset_paths <- as.list(dataset_paths)
  } else {
    # Individual file mode
    missing <- dataset_path[!file.exists(dataset_path)]
    if (length(missing) > 0) {
      abort(c(
        "Dataset file(s) not found:",
        paste0("x ", missing)
      ))
    }
    dataset_paths <- as.list(dataset_path)
  }

  n_datasets <- length(dataset_paths)
  cli_alert_info("Validating {n_datasets} dataset(s) against {toupper(standard)} v{version}")
  if (length(rules) > 0) {
    cli_alert_info("Running {length(rules)} specific rule(s)")
  }

  # --- Build Validation_args ---
  Validation_args <- .core_env$models$Validation_args

  args <- Validation_args(
    cache          = cache_path,
    pool_size      = as.integer(pool_size),
    dataset_paths  = dataset_paths,
    log_level      = "disabled",
    report_template = report_template,
    standard       = standard,
    version        = gsub("\\.", "-", version),
    substandard    = substandard %||% "",
    use_case       = use_case %||% "",
    controlled_terminology_package = as.list(controlled_terminology),
    output         = output,
    output_format  = as.list(output_format),
    raw_report     = raw_report,
    define_version = "",
    external_dictionaries = ext_dict,
    rules          = as.list(rules),
    exclude_rules  = as.list(exclude_rules),
    local_rules    = local_rules %||% "",
    custom_standard = custom_standard,
    progress       = progress,
    define_xml_path = define_xml_path %||% "",
    validate_xml   = if (!is.null(define_xml_path)) TRUE else FALSE,
    jsonata_custom_functions = list(),
    max_report_rows = as.integer(max_report_rows),
    max_errors_per_rule = reticulate::tuple(
      as.integer(max_errors_per_rule[1]),
      as.logical(max_errors_per_rule[2])
    ),
    encoding       = encoding
  )

  # --- Run validation ---
  cli_alert_info("Running CORE validation engine...")
  start_time <- Sys.time()

  tryCatch({
    .core_env$scripts$run_validation(args)
  },
  error = function(e) {
    abort(c(
      "CORE validation failed.",
      "x" = conditionMessage(e),
      "i" = "Check that the cache is populated and the standard/version is valid."
    ))
  })

  elapsed <- as.numeric(difftime(Sys.time(), start_time, units = "secs"))
  cli_alert_success("Validation complete in {round(elapsed, 1)}s")

  # --- Parse and return results ---
  # Look for JSON output file
  json_output <- paste0(output, ".json")
  xlsx_output <- paste0(output, ".xlsx")

  result <- list(
    output_files = character(0),
    elapsed_time = elapsed,
    n_datasets   = n_datasets,
    standard     = standard,
    version      = version
  )

  if (file.exists(json_output)) {
    result$output_files <- c(result$output_files, json_output)
    cli_alert_success("JSON report: {json_output}")

    # Parse JSON into tibble
    report_data <- jsonlite::fromJSON(json_output, simplifyVector = TRUE)
    result$report <- report_data

    # --- Conformance_Details (metadata about the run) ---
    if ("Conformance_Details" %in% names(report_data)) {
      result$conformance <- report_data$Conformance_Details
    }

    # --- Dataset_Details (files validated) ---
    if ("Dataset_Details" %in% names(report_data)) {
      dd <- report_data$Dataset_Details
      if (is.data.frame(dd) && nrow(dd) > 0) {
        result$dataset_details <- tibble::as_tibble(dd)
      }
    }

    # --- Issue_Details (the primary detailed issues table) ---
    if ("Issue_Details" %in% names(report_data)) {
      issues <- report_data$Issue_Details
      if (is.data.frame(issues) && nrow(issues) > 0) {
        result$issues <- tibble::as_tibble(issues)
        n_issues <- nrow(result$issues)
        n_rules_flagged <- length(unique(issues$core_id))
        cli_alert_info("{n_issues} issue(s) found across {n_rules_flagged} rule(s)")
      } else {
        result$issues <- tibble::tibble()
        cli_alert_success("No issues found!")
      }
    }

    # --- Issue_Summary (aggregated issue counts by dataset x rule) ---
    if ("Issue_Summary" %in% names(report_data)) {
      summ <- report_data$Issue_Summary
      if (is.data.frame(summ) && nrow(summ) > 0) {
        result$issue_summary <- tibble::as_tibble(summ)
      }
    }

    # --- Rules_Report (status of every rule: SUCCESS/SKIPPED/ERROR/ISSUE) ---
    if ("Rules_Report" %in% names(report_data)) {
      rr <- report_data$Rules_Report
      if (is.data.frame(rr) && nrow(rr) > 0) {
        result$rules_report <- tibble::as_tibble(rr)

        # Compute status breakdown
        status_counts <- table(rr$status)
        for (s in names(status_counts)) {
          cli_alert_info("  {s}: {status_counts[[s]]} rule(s)")
        }
      }
    }
  }

  if (file.exists(xlsx_output)) {
    result$output_files <- c(result$output_files, xlsx_output)
    cli_alert_success("Excel report: {xlsx_output}")
  }

  class(result) <- c("core_validation_result", "list")
  result
}


#' Print method for CORE validation results
#'
#' @param x A core_validation_result object.
#' @param ... Additional arguments (ignored).
#' @export
print.core_validation_result <- function(x, ...) {
  cli::cli_h1("CORE Validation Result")
  cli::cli_text("{.strong Standard:} {toupper(x$standard)} v{x$version}")
  cli::cli_text("{.strong Datasets:} {x$n_datasets}")
  cli::cli_text("{.strong Elapsed:} {round(x$elapsed_time, 1)}s")

  # Conformance details
 if (!is.null(x$conformance)) {
    cli::cli_text("{.strong Engine:} CORE v{x$conformance$CORE_Engine_Version}")
  }

  # Rules report status breakdown
  if (!is.null(x$rules_report) && nrow(x$rules_report) > 0) {
    status_counts <- table(x$rules_report$status)
    cli::cli_h2("Rules Status")
    for (s in names(status_counts)) {
      cli::cli_text("  {s}: {status_counts[[s]]}")
    }
  }

  # Issues
  if (!is.null(x$issues)) {
    n <- nrow(x$issues)
    if (n > 0) {
      cli::cli_h2("Issues ({n} total)")
      if ("core_id" %in% names(x$issues)) {
        rule_counts <- sort(table(x$issues$core_id), decreasing = TRUE)
        top_n <- min(10, length(rule_counts))
        cli::cli_text("{.strong Top rules by issue count:}")
        for (i in seq_len(top_n)) {
          cli::cli_text("  {names(rule_counts)[i]}: {rule_counts[i]}")
        }
      }
      # Issues by dataset
      if ("dataset" %in% names(x$issues)) {
        ds_counts <- sort(table(x$issues$dataset), decreasing = TRUE)
        cli::cli_text("")
        cli::cli_text("{.strong Issues by dataset:}")
        for (i in seq_along(ds_counts)) {
          cli::cli_text("  {names(ds_counts)[i]}: {ds_counts[i]}")
        }
      }
    } else {
      cli::cli_alert_success("No issues found!")
    }
  }

  if (length(x$output_files) > 0) {
    cli::cli_h2("Output files")
    for (f in x$output_files) {
      cli::cli_text("  {f}")
    }
  }
  invisible(x)
}
