# ============================================================================
# Tests for connection.R — core_setup, core_version, ensure_core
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

test_that("core_setup fails without valid path", {
  expect_error(
    core_setup("/nonexistent/path"),
    "CORE engine path not found|cannot be found|Invalid engine path|does not exist"
  )
})

test_that("core_setup fails with directory that lacks core.py", {
  tmp <- tempdir()
  expect_error(
    core_setup(tmp),
    "core.py"
  )
})

test_that("core_setup works with valid engine path", {
  core_path <- find_core_path()
  skip_if(is.null(core_path), "CORE engine not available")
  expect_true(core_setup(core_path))
})

test_that("core_version returns a version string", {
  core_path <- find_core_path()
  skip_if(is.null(core_path), "CORE engine not available")
  core_setup(core_path)
  ver <- core_version()
  expect_type(ver, "character")
  expect_match(ver, "^\\d+\\.\\d+")
})

test_that("core_is_initialized returns TRUE after setup", {
  core_path <- find_core_path()
  skip_if(is.null(core_path), "CORE engine not available")
  core_setup(core_path)
  expect_true(cdiscoreR:::core_is_initialized())
})
