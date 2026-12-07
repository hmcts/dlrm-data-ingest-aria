locals {
  aria_container_locations = {
    curated_bronze    = { container = "bronze", account = "curated", path = "" }
    curated_silver    = { container = "silver", account = "curated", path = "" }
    curated_gold      = { container = "gold", account = "curated", path = "" }
    landing_sqlserver = { container = "landing", account = "landing", path = "SQLServer" }
    html_template     = { container = "html-template", account = "landing", path = "" }
    raw               = { container = "raw", account = "raw", path = "" }
    external_csv      = { container = "external-csv", account = "external", path = "" }
  }

  aria_storage_account_names = {
    for lz in keys(var.landing_zones) : lz => {
      curated  = data.azurerm_storage_account.curated[lz].name
      landing  = data.azurerm_storage_account.landing[lz].name
      raw      = data.azurerm_storage_account.raw[lz].name
      external = data.azurerm_storage_account.external[lz].name
    }
  }

  aria_location_urls = {
    for lz in keys(var.landing_zones) : lz => {
      for key, loc in local.aria_container_locations :
      key => format("abfss://%s@%s.dfs.core.windows.net/%s", loc.container, local.aria_storage_account_names[lz][loc.account], loc.path)
    }
  }
}

############################### sbox00 #############################

resource "databricks_external_location" "aria_sbox00" {
  for_each = var.env == "sbox" ? local.aria_location_urls["00"] : {}
  provider = databricks.sbox-00

  name            = "aria_${each.key}_${var.env}00"
  url             = each.value
  credential_name = databricks_storage_credential.external_sbox00[0].id

  comment        = "Managed by TF"
  isolation_mode = "ISOLATED"

  depends_on = [
    databricks_metastore_assignment.workspace_00,
    azurerm_role_assignment.curated_uc,
    azurerm_role_assignment.landing_uc,
    azurerm_role_assignment.raw_uc,
    azurerm_role_assignment.external_uc,
  ]
}

resource "databricks_grants" "aria_locations_sbox00" {
  for_each = databricks_external_location.aria_sbox00
  provider = databricks.sbox-00

  external_location = each.value.id

  grant {
    principal  = databricks_group.aria_admins.display_name
    privileges = ["ALL_PRIVILEGES", "MANAGE"]
  }
}

############################### stg00 #############################

resource "databricks_external_location" "aria_stg00" {
  for_each = var.env == "stg" ? local.aria_location_urls["00"] : {}
  provider = databricks.stg-00

  name            = "aria_${each.key}_${var.env}00"
  url             = each.value
  credential_name = databricks_storage_credential.external_stg00[0].id

  comment        = "Managed by TF"
  isolation_mode = "ISOLATED"

  depends_on = [
    databricks_metastore_assignment.workspace_stg00,
    azurerm_role_assignment.curated_uc,
    azurerm_role_assignment.landing_uc,
    azurerm_role_assignment.raw_uc,
    azurerm_role_assignment.external_uc,
  ]
}

resource "databricks_grants" "aria_locations_stg00" {
  for_each = databricks_external_location.aria_stg00
  provider = databricks.stg-00

  external_location = each.value.id

  grant {
    principal  = databricks_group.aria_admins.display_name
    privileges = ["ALL_PRIVILEGES", "MANAGE"]
  }
}

############################### stg01 #############################

resource "databricks_external_location" "aria_stg01" {
  for_each = var.env == "stg" ? lookup(local.aria_location_urls, "01", {}) : {}
  provider = databricks.stg-01

  name            = "aria_${each.key}_${var.env}01"
  url             = each.value
  credential_name = databricks_storage_credential.external_stg01[0].id

  comment        = "Managed by TF"
  isolation_mode = "ISOLATED"

  depends_on = [
    databricks_metastore_assignment.workspace_stg01,
    azurerm_role_assignment.curated_uc,
    azurerm_role_assignment.landing_uc,
    azurerm_role_assignment.raw_uc,
    azurerm_role_assignment.external_uc,
  ]
}

resource "databricks_grants" "aria_locations_stg01" {
  for_each = databricks_external_location.aria_stg01
  provider = databricks.stg-01

  external_location = each.value.id

  grant {
    principal  = databricks_group.aria_admins.display_name
    privileges = ["ALL_PRIVILEGES", "MANAGE"]
  }
}

############################### prod00 #############################

resource "databricks_external_location" "aria_prod00" {
  for_each = var.env == "prod" ? local.aria_location_urls["00"] : {}
  provider = databricks.prod-00

  name            = "aria_${each.key}_${var.env}00"
  url             = each.value
  credential_name = databricks_storage_credential.external_prod00[0].id

  comment        = "Managed by TF"
  isolation_mode = "ISOLATED"

  depends_on = [
    databricks_metastore_assignment.workspace_prod00,
    azurerm_role_assignment.curated_uc,
    azurerm_role_assignment.landing_uc,
    azurerm_role_assignment.raw_uc,
    azurerm_role_assignment.external_uc,
  ]
}

resource "databricks_grants" "aria_locations_prod00" {
  for_each = databricks_external_location.aria_prod00
  provider = databricks.prod-00

  external_location = each.value.id

  grant {
    principal  = databricks_group.aria_admins.display_name
    privileges = ["ALL_PRIVILEGES", "MANAGE"]
  }
}
