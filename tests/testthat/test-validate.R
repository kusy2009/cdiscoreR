# ============================================================================
# Tests for validate.R — core_validate against real SDTM data
# ============================================================================

# Helper to find project root testdata
get_testdata_path <- function(...) {
  pkg_root <- normalizePath(file.path(testthat::test_path(), "..", ".."),
                            mustWork = FALSE)
  file.path(pkg_root, "testdata", ...)
}

setup_engine <- function() {
  if (!cdiscoreR:::core_is_initialized()) {
    core_path <- Sys.getenv("CORE_PATH", unset = NA)
    if (is.na(core_path) || core_path == "") {
      candidates <- c(
        normalizePath(file.path(testthat::test_path(), "..", "..", "cdisc-rules-engine"),
                      mustWork = FALSE),
        normalizePath("~/cdisc-rules-engine", mustWork = FALSE)
      )
      core_path <- Find(dir.exists, candidates)
    }
    skip_if(is.null(core_path) || !dir.exists(core_path),
            "CORE engine not available")
    core_setup(core_path)
  }
}

test_that("core_validate requires data or dataset_path", {
  setup_engine()
  expect_error(core_validate(), "data.*dataset_path")
})

test_that("core_validate rejects non-existent data directory", {
  setup_engine()
  expect_error(
    core_validate(data = "/tmp/nonexistent_dir_12345"),
    "does not exist"
  )
})

test_that("core_validate rejects non-existent dataset_path", {
  setup_engine()
  expect_error(
    core_validate(dataset_path = "/tmp/nonexistent_file.xpt"),
    "does not exist"
  )
})

test_that("core_validate runs against single XPT file", {
  setup_engine()
  xpt_file <- get_testdata_path("sdtm", "ae.xpt")
  skip_if(!file.exists(xpt_file), "Test XPT file not available")

  result <- core_validate(
    dataset_path = xpt_file,
    standard     = "sdtmig",
    version      = "3-3"
  )
  expect_s3_class(result, "core_validation_result")
  expect_true("issues" %in% names(result))
  expect_s3_class(result$issues, "tbl_df")
})

test_that("core_validate runs against SDTM data directory", {
  setup_engine()
  sdtm_dir <- get_testdata_path("sdtm")
  skip_if(!dir.exists(sdtm_dir), "Test SDTM directory not available")

  result <- core_validate(
    data     = sdtm_dir,
    standard = "sdtmig",
    version  = "3-3"
  )
  expect_s3_class(result, "core_validation_result")
  expect_true("issues" %in% names(result))
  expect_s3_class(result$issues, "tbl_df")
})

test_that("core_validate result has expected columns", {
  setup_engine()
  xpt_file <- get_testdata_path("sdtm", "dm.xpt")
  skip_if(!file.exists(xpt_file), "DM test file not available")

  result <- core_validate(
    dataset_path = xpt_file,
    standard     = "sdtmig",
    version      = "3-3"
  )
  issues <- result$issues
  if (nrow(issues) > 0) {
    expect_true(any(c("rule_id", "core_id", "message", "severity",
                       "domain", "dataset") %in% names(issues)))
  }
})

test_that("core_validate print method works", {
  setup_engine()
  xpt_file <- get_testdata_path("sdtm", "dm.xpt")
  skip_if(!file.exists(xpt_file), "DM test file not available")

  result <- core_validate(
    dataset_path = xpt_file,
    standard     = "sdtmig",
    version      = "3-3"
  )
  # cli output may go to message or stdout depending on context
  out <- capture.output(print(result), type = "message")
  expect_true(any(grepl("CORE Validation|Validation Result|Standard", out)))
})
