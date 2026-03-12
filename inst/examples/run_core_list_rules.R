# =============================================================================
# List rules for a specific standard and version
#
# =============================================================================

project_folder <- normalizePath(file.path(dirname(sys.frame(1)$ofile), "..", ".."),
                                mustWork = FALSE)
source(file.path(project_folder, "inst", "examples", "config.R"))

# --- List rules for SDTMIG 3.4 ---
rules_34 <- core_list_rules("sdtmig", "3-4")
cat("SDTM-IG 3.4 rules:", nrow(rules_34), "\n")
print(rules_34)

jsonlite::write_json(rules_34, file.path(project_folder, "json", "core_rules_sdtmig_34.json"),
                     auto_unbox = TRUE)

# --- List rules for SDTMIG 3.3 ---
rules_33 <- core_list_rules("sdtmig", "3-3")
cat("\nSDTM-IG 3.3 rules:", nrow(rules_33), "\n")

jsonlite::write_json(rules_33, file.path(project_folder, "json", "core_rules_sdtmig_33.json"),
                     auto_unbox = TRUE)

# --- List rules for SDTMIG 3.2 ---
rules_32 <- core_list_rules("sdtmig", "3-2")
cat("\nSDTM-IG 3.2 rules:", nrow(rules_32), "\n")

jsonlite::write_json(rules_32, file.path(project_folder, "json", "core_rules_sdtmig_32.json"),
                     auto_unbox = TRUE)

# --- List rules for ADaMIG 1.3 ---
rules_adam <- core_list_rules("adamig", "1-3")
cat("\nADaM-IG 1.3 rules:", nrow(rules_adam), "\n")

jsonlite::write_json(rules_adam, file.path(project_folder, "json", "core_rules_adamig_13.json"),
                     auto_unbox = TRUE)

cat("\nSaved to json/\n")
