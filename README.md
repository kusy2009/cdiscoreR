# cdiscoreR

<!-- badges: start -->
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)
[![Python 3.12](https://img.shields.io/badge/python-3.12-blue.svg)](https://www.python.org/downloads/release/python-3120)
[![CORE Engine v0.15](https://img.shields.io/badge/CORE_Engine-v0.15-green.svg)](https://github.com/cdisc-org/cdisc-rules-engine)
<!-- badges: end -->

> **Proof of Concept** — An R interface to the [CDISC Open Rules Engine (CORE)](https://github.com/cdisc-org/cdisc-rules-engine) for validating SDTM, ADaM, SEND, and USDM datasets directly from R.

## Overview

**cdiscoreR** provides native R bindings to the CDISC CORE Rules Engine v0.15 via [reticulate](https://rstudio.github.io/reticulate/). It wraps the Python engine so R users can run conformance checks without touching the command line, and returns results as tidy [tibbles](https://tibble.tidyverse.org/) for seamless integration with the [pharmaverse](https://pharmaverse.org/) ecosystem.

### Acknowledgement

This project is inspired by the [cdisc-core-sas](https://github.com/lexjansen/cdisc-core-sas) Proof of Concept by [Lex Jansen](https://github.com/lexjansen), which demonstrated running CORE within SAS. cdiscoreR brings the same concept to the R community.

## Installation

### Prerequisites

- **R** ≥ 4.1.0
- **Python** 3.12 (required by the CORE engine)

### Step 1: Clone this repository

```bash
git clone https://github.com/kusy2009/cdiscoreR.git
cd cdiscoreR
```

### Step 2: Clone the CDISC Rules Engine

```bash
git clone https://github.com/cdisc-org/cdisc-rules-engine.git
```

### Step 3: Install Python dependencies

```bash
# Optional: create a virtual environment
python3 -m venv .venv
source .venv/bin/activate        # Linux/Mac
# .\.venv\Scripts\Activate       # Windows

# Install requirements
pip install -r requirements.txt
```

### Step 4: Install R dependencies

```r
install.packages(c("reticulate", "jsonlite", "tibble", "dplyr", "cli", "rlang"))

# Install cdiscoreR (from the repo root)
devtools::install()
```

## Configuration

Set the following environment variables in `.Renviron`, `.env`, or your shell:

| Variable | Description | Required |
|----------|-------------|----------|
| `CORE_PATH` | Path to the local `cdisc-rules-engine` clone | Yes (or pass to `core_setup()`) |
| `CDISC_LIBRARY_API_KEY` | CDISC Library API key for cache updates | Only for `core_update_cache()` |
| `RETICULATE_PYTHON` | Path to the Python 3.12 binary | If reticulate can't find it |

See [`env.example`](env.example) for a template.

## Quick start

```r
library(cdiscoreR)

# Initialize the CORE engine
core_setup("./cdisc-rules-engine")

# Check version
core_version()
#> [1] "0.15.0"

# Update the rules cache (first time only; requires API key)
core_update_cache(apikey = "your-api-key")

# Validate SDTM datasets
result <- core_validate(
  data     = "./testdata/sdtm",
  standard = "sdtmig",
  version  = "3.4"
)

# View results
print(result)
result$issues        # tibble of all validation issues
result$rules_report  # tibble of rule-level pass/fail summary
```

## Functions

| Function | Description |
|----------|-------------|
| `core_setup()` | Initialize the CORE engine |
| `core_version()` | Get the CORE engine version |
| `core_update_cache()` | Update the rules cache from CDISC Library |
| `core_list_rule_sets()` | List available standards and versions |
| `core_list_rules()` | List rules for a standard/version |
| `core_list_ct()` | List controlled terminology packages |
| `core_list_dataset_metadata()` | Get dataset-level metadata |
| `core_validate()` | Validate datasets against CDISC rules |

## Examples

The package ships with example scripts in `inst/examples/`:

```r
# Find examples on your system after installation
system.file("examples", package = "cdiscoreR")
```

| Script | Description |
|--------|-------------|
| `config.R` | Shared configuration (engine path, Python setup) |
| `run_core_update_cache.R` | Update the rules cache |
| `run_core_list_rule_sets.R` | List available rule sets |
| `run_core_list_rules.R` | List rules for a standard/version |
| `run_core_list_ct.R` | List controlled terminology packages |
| `run_core_list_dataset_metadata.R` | Get dataset metadata |
| `run_core_validate_data.R` | Full SDTM validation |
| `run_core_validate_data_select.R` | Validate selected datasets with specific rules |
| `run_core_validate_data_json.R` | Validate Dataset-JSON files |
| `run_core_validate_data_custom_standard.R` | Validate with a custom standard |

## How it works

cdiscoreR is a thin bridge between R and the Python-based CORE engine:

```
R session
  └── cdiscoreR (R functions)
        └── reticulate
              └── cdisc-rules-engine (Python)
                    └── rules cache (pkl files)
```

1. **`core_setup()`** imports the Python CORE modules into R's session via reticulate
2. **`core_validate()`** builds a Python `Validation_args` object, calls `run_validation()`, parses the JSON output into tidy tibbles
3. **`core_list_*()`** functions read the pre-built rules cache (pickle files) and return R tibbles

The package adds no logic of its own — every validation result is byte-identical to what the Python CLI produces.

## Versioning

This package follows the CORE engine release cycle. Each release is tagged to match:

| Tag | CORE Engine | Notes |
|-----|-------------|-------|
| `core-v0.15` | v0.15.0 | Current |

## Issues

When encountering issues, please open an issue at [github.com/kusy2009/cdiscoreR/issues](https://github.com/kusy2009/cdiscoreR/issues).

## License

![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)

This project is licensed under the [MIT License](LICENSE).

The CDISC CORE Engine is separately licensed under the [MIT License](LICENSE-CDISC_RULES_ENGINE) — Copyright © 2022 CDISC.
