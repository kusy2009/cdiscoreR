# ============================================================================
# Tests for cache.R — core_list_rule_sets, core_list_rules, core_list_ct
# ============================================================================

# Helper to find CORE engine path
find_core_path <- function() {
  core_path <- Sys.getenv("CORE_PATH", unset = NA)
  if (!is.na(core_path) && dir.exists(core_path)) return(core_path)

  candidates <- c(
    normalizePath(file.path(testthat::test_path(), "..", "..", "cdisc-rules-engine"),
                  mustWork = FALSE),
    normalizePath("~/cdisc-rules-engine", mustWork = FALSE)
  )
  Find(dir.exists, candidates)
}

setup_engine <- function() {
  if (!cdiscoreR:::core_is_initialized()) {
    core_path <- find_core_path()
    skip_if(is.null(core_path) || !dir.exists(core_path),
            "CORE engine not available")
    core_setup(core_path)
  }
}

test_that("core_list_rule_sets returns a tibble", {
  setup_engine()
  result <- core_list_rule_sets()
  expect_s3_class(result, "tbl_df")
  expect_true(nrow(result) > 0)
  expect_true(all(c("standard", "version") %in% names(result)))
})

test_that("core_list_rule_sets contains sdtmig", {
  setup_engine()
  result <- core_list_rule_sets()
  expect_true("sdtmig" %in% result$standard)
})

test_that("core_list_rules returns rules for sdtmig 3-4", {
  setup_engine()
  rules <- core_list_rules("sdtmig", "3-4")
  expect_s3_class(rules, "tbl_df")
  expect_true(nrow(rules) > 0)
  expect_true("core_id" %in% names(rules))
  expect_true(nrow(rules) > 50)
})

test_that("core_list_rules warns for invalid standard/version", {
  setup_engine()
  expect_warning(
    core_list_rules("nonexistent", "99-99"),
    "No rules found"
  )
})

test_that("core_list_ct returns CT packages", {
  setup_engine()
  ct <- core_list_ct()
  expect_type(ct, "character")
  expect_true(length(ct) > 0)
  expect_true(any(grepl("sdtmct", ct)))
})

test_that("core_list_ct filters by subset", {
  setup_engine()
  sdtm_ct <- core_list_ct(subsets = "sdtm")
  all_ct <- core_list_ct()
  expect_true(length(sdtm_ct) <= length(all_ct))
})

test_that("core_list_dataset_metadata works with XPT files", {
  setup_engine()

  # Use testdata from the package
  pkg_root <- normalizePath(file.path(testthat::test_path(), "..", ".."),
                            mustWork = FALSE)
  xpt_file <- file.path(pkg_root, "testdata", "sdtm", "ae.xpt")
  skip_if(!file.exists(xpt_file), "Test XPT file not available")

  meta <- core_list_dataset_metadata(xpt_file)
  expect_s3_class(meta, "tbl_df")
  expect_true(nrow(meta) > 0)
  expect_true("domain" %in% names(meta))
})
