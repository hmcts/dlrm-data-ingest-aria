locals {
  db_workspace_configs = {
    for lz_key in keys(var.landing_zones) :
    "${var.env}-${lz_key}" => {
      databricks_ws_name = "ingest${lz_key}-product-databricks001-${var.env}"
      databricks_rg_name = "ingest${lz_key}-main-${var.env}"
      key_vault_name     = "ingest${lz_key}-meta002-${var.env}"
      key_vault_rg_name  = "ingest${lz_key}-main-${var.env}"
    }
  }
}

data "azurerm_databricks_workspace" "db_ws" {
  for_each = local.db_workspace_configs

  name                = each.value.databricks_ws_name
  resource_group_name = each.value.databricks_rg_name
}

output "workspace_host" {
  value = {
    for key, ws in data.azurerm_databricks_workspace.db_ws :
    key => {
      ws_rl               = ws.workspace_url
      name                = ws.name
      resource_group_name = ws.resource_group_name

    }
  }
}

provider "databricks" {
  alias                       = "sbox-00"
  azure_workspace_resource_id = try(data.azurerm_databricks_workspace.db_ws["sbox-00"].id, null)
  host                        = try(data.azurerm_databricks_workspace.db_ws["sbox-00"].workspace_url, null)
  auth_type                   = "azure-cli"

  azure_client_id     = data.azurerm_client_config.current.client_id
  azure_client_secret = data.azurerm_key_vault_secret.client_secret.value
  azure_tenant_id     = data.azurerm_client_config.current.tenant_id

  skip_verify = var.env != "sbox"
}

provider "databricks" {
  alias                       = "sbox-01"
  azure_workspace_resource_id = try(data.azurerm_databricks_workspace.db_ws["sbox-01"].id, null)
  host                        = try(data.azurerm_databricks_workspace.db_ws["sbox-01"].workspace_url, null)
  auth_type                   = "azure-cli"

  azure_client_id     = data.azurerm_client_config.current.client_id
  azure_client_secret = data.azurerm_key_vault_secret.client_secret.value
  azure_tenant_id     = data.azurerm_client_config.current.tenant_id

  skip_verify = var.env != "sbox"
}

provider "databricks" {
  alias                       = "sbox-02"
  azure_workspace_resource_id = try(data.azurerm_databricks_workspace.db_ws["sbox-02"].id, null)
  host                        = try(data.azurerm_databricks_workspace.db_ws["sbox-02"].workspace_url, null)
  auth_type                   = "azure-cli"

  azure_client_id     = data.azurerm_client_config.current.client_id
  azure_client_secret = data.azurerm_key_vault_secret.client_secret.value
  azure_tenant_id     = data.azurerm_client_config.current.tenant_id

  skip_verify = var.env != "sbox"
}

provider "databricks" {
  alias                       = "stg-00"
  azure_workspace_resource_id = try(data.azurerm_databricks_workspace.db_ws["stg-00"].id, null)
  host                        = try(data.azurerm_databricks_workspace.db_ws["stg-00"].workspace_url, null)
  auth_type                   = "azure-cli"

  azure_client_id     = data.azurerm_client_config.current.client_id
  azure_client_secret = data.azurerm_key_vault_secret.client_secret.value
  azure_tenant_id     = data.azurerm_client_config.current.tenant_id

  skip_verify = var.env != "stg"
}

provider "databricks" {
  alias                       = "stg-01"
  azure_workspace_resource_id = try(data.azurerm_databricks_workspace.db_ws["stg-01"].id, null)
  host                        = try(data.azurerm_databricks_workspace.db_ws["stg-01"].workspace_url, null)
  auth_type                   = "azure-cli"

  azure_client_id     = data.azurerm_client_config.current.client_id
  azure_client_secret = data.azurerm_key_vault_secret.client_secret.value
  azure_tenant_id     = data.azurerm_client_config.current.tenant_id

  skip_verify = var.env != "stg"
}

provider "databricks" {
  alias                       = "prod-00"
  azure_workspace_resource_id = try(data.azurerm_databricks_workspace.db_ws["prod-00"].id, null)
  host                        = try(data.azurerm_databricks_workspace.db_ws["prod-00"].workspace_url, null)
  auth_type                   = "azure-cli"

  azure_client_id     = data.azurerm_client_config.current.client_id
  azure_client_secret = data.azurerm_key_vault_secret.client_secret.value
  azure_tenant_id     = data.azurerm_client_config.current.tenant_id

  skip_verify = var.env != "prod"
}

##kv scope and config file for sbox00
resource "databricks_dbfs_file" "config_file_sbox00" {
  count = var.env == "sbox" ? 1 : 0

  provider = databricks.sbox-00

  content_base64 = base64encode(templatefile("${path.module}/config.json.tmpl", {
    env    = "sbox"
    lz_key = "00"
  }))

  path = "/configs/config.json"
}

resource "databricks_secret_scope" "kv-scope-sbox00" {
  count    = var.env == "sbox" ? 1 : 0
  provider = databricks.sbox-00
  name     = "ingest00-meta002-sbox"

  keyvault_metadata {
    resource_id = data.azurerm_key_vault.logging_vault["00"].id
    dns_name    = data.azurerm_key_vault.logging_vault["00"].vault_uri
  }
}

##kv scope and config file for stg00
resource "databricks_dbfs_file" "config_file_stg00" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-00

  content_base64 = base64encode(templatefile("${path.module}/config.json.tmpl", {
    env    = "stg"
    lz_key = "00"
  }))

  path = "/configs/config.json"
}

resource "databricks_secret_scope" "kv-scope-stg00" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-00
  name     = "ingest00-meta002-stg"

  keyvault_metadata {
    resource_id = data.azurerm_key_vault.logging_vault["00"].id
    dns_name    = data.azurerm_key_vault.logging_vault["00"].vault_uri
  }
}

##kv scope and config file for stg01
resource "databricks_dbfs_file" "config_file_stg01" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-01

  content_base64 = base64encode(templatefile("${path.module}/config.json.tmpl", {
    env    = "stg"
    lz_key = "01"
  }))

  path = "/configs/config.json"
}

resource "databricks_secret_scope" "kv-scope-stg01" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-01
  name     = "ingest01-meta002-stg"

  keyvault_metadata {
    resource_id = data.azurerm_key_vault.logging_vault["01"].id
    dns_name    = data.azurerm_key_vault.logging_vault["01"].vault_uri
  }
}

##kv scope and config file for prod00
resource "databricks_secret_scope" "kv-scope-prod00" {

  count    = var.env == "prod" ? 1 : 0
  provider = databricks.prod-00
  name     = "ingest00-meta002-prod"

  keyvault_metadata {
    resource_id = data.azurerm_key_vault.logging_vault["00"].id
    dns_name    = data.azurerm_key_vault.logging_vault["00"].vault_uri
  }
}

resource "databricks_dbfs_file" "config_file_prod00" {
  count    = var.env == "prod" ? 1 : 0
  provider = databricks.prod-00

  content_base64 = base64encode(templatefile("${path.module}/config.json.tmpl", {
    env    = "prod"
    lz_key = "00"
  }))

  path = "/configs/config.json"
}

resource "databricks_instance_pool" "config_file_sbox00" {
  count    = var.env == "sbox" ? 1 : 0
  provider = databricks.sbox-00

  instance_pool_name                    = "aria-pool-${var.env}00"
  min_idle_instances                    = var.min_capacity
  max_capacity                          = var.max_capacity
  node_type_id                          = var.node_type_id
  idle_instance_autotermination_minutes = 60
}

resource "databricks_instance_pool" "config_file_stg00" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-00

  instance_pool_name                    = "aria-pool-${var.env}00"
  min_idle_instances                    = var.min_capacity
  max_capacity                          = var.max_capacity
  node_type_id                          = var.node_type_id
  idle_instance_autotermination_minutes = 60
}

resource "databricks_instance_pool" "config_file_stg01" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-01

  instance_pool_name                    = "aria-pool-${var.env}01"
  min_idle_instances                    = var.min_capacity
  max_capacity                          = var.max_capacity
  node_type_id                          = var.node_type_id
  idle_instance_autotermination_minutes = 60
}

resource "databricks_instance_pool" "config_file_prod00" {
  count    = var.env == "prod" ? 1 : 0
  provider = databricks.prod-00

  instance_pool_name                    = "aria-pool-${var.env}00"
  min_idle_instances                    = var.min_capacity
  max_capacity                          = var.max_capacity
  node_type_id                          = var.node_type_id
  idle_instance_autotermination_minutes = 60
}

resource "databricks_service_principal" "databricks_sp_sbox_00" {
  count    = var.env == "sbox" ? 1 : 0
  provider = databricks.sbox-00

  display_name = "aria-job-runner"

  workspace_access      = true
  databricks_sql_access = true
}

resource "databricks_service_principal" "databricks_sp_stg_00" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-00

  display_name = "aria-job-runner"

  workspace_access      = true
  databricks_sql_access = true
}

resource "databricks_service_principal" "databricks_sp_stg_01" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-01

  display_name = "aria-job-runner"

  workspace_access      = true
  databricks_sql_access = true
}

resource "databricks_service_principal" "databricks_sp_prod_00" {
  count    = var.env == "prod" ? 1 : 0
  provider = databricks.prod-00

  display_name = "aria-job-runner"

  workspace_access      = true
  databricks_sql_access = true
}

locals {
  job_runner_sps = merge(
    var.env == "sbox" ? { "sbox-00" = databricks_service_principal.databricks_sp_sbox_00[0].application_id } : {},
    var.env == "stg" ? {
      "stg-00" = databricks_service_principal.databricks_sp_stg_00[0].application_id
      "stg-01" = databricks_service_principal.databricks_sp_stg_01[0].application_id
    } : {},
    var.env == "prod" ? { "prod-00" = databricks_service_principal.databricks_sp_prod_00[0].application_id } : {},
  )
}

data "databricks_service_principal" "job_runner" {
  for_each = local.job_runner_sps
  provider = databricks.account

  application_id = each.value
}

resource "databricks_group_member" "job_runner_sp" {
  for_each = data.databricks_service_principal.job_runner
  provider = databricks.account

  group_id  = databricks_group.aria_admins.id
  member_id = each.value.id
}

resource "databricks_access_control_rule_set" "job_runner_sp" {
  for_each = data.databricks_service_principal.job_runner
  provider = databricks.account

  name = "accounts/${var.databricks_account_id}/servicePrincipals/${each.value.application_id}/ruleSets/default"

  grant_rules {
    principals = [databricks_group.aria_admins.acl_principal_id]
    role       = "roles/servicePrincipal.user"
  }

  grant_rules {
    principals = [data.databricks_service_principal.ado_pipeline.acl_principal_id]
    role       = "roles/servicePrincipal.manager"
  }
}

resource "databricks_permissions" "job_runner_pool_sbox00" {
  count    = var.env == "sbox" ? 1 : 0
  provider = databricks.sbox-00

  instance_pool_id = databricks_instance_pool.config_file_sbox00[0].id

  access_control {
    service_principal_name = databricks_service_principal.databricks_sp_sbox_00[0].application_id
    permission_level       = "CAN_ATTACH_TO"
  }
}

resource "databricks_permissions" "job_runner_pool_stg00" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-00

  instance_pool_id = databricks_instance_pool.config_file_stg00[0].id

  access_control {
    service_principal_name = databricks_service_principal.databricks_sp_stg_00[0].application_id
    permission_level       = "CAN_ATTACH_TO"
  }
}

resource "databricks_permissions" "job_runner_pool_stg01" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-01

  instance_pool_id = databricks_instance_pool.config_file_stg01[0].id

  access_control {
    service_principal_name = databricks_service_principal.databricks_sp_stg_01[0].application_id
    permission_level       = "CAN_ATTACH_TO"
  }
}

resource "databricks_permissions" "job_runner_pool_prod00" {
  count    = var.env == "prod" ? 1 : 0
  provider = databricks.prod-00

  instance_pool_id = databricks_instance_pool.config_file_prod00[0].id

  access_control {
    service_principal_name = databricks_service_principal.databricks_sp_prod_00[0].application_id
    permission_level       = "CAN_ATTACH_TO"
  }
}

resource "databricks_secret_acl" "job_runner_sbox00" {
  count    = var.env == "sbox" ? 1 : 0
  provider = databricks.sbox-00

  scope      = databricks_secret_scope.kv-scope-sbox00[0].name
  principal  = databricks_service_principal.databricks_sp_sbox_00[0].application_id
  permission = "READ"
}

resource "databricks_secret_acl" "job_runner_stg00" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-00

  scope      = databricks_secret_scope.kv-scope-stg00[0].name
  principal  = databricks_service_principal.databricks_sp_stg_00[0].application_id
  permission = "READ"
}

resource "databricks_secret_acl" "job_runner_stg01" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-01

  scope      = databricks_secret_scope.kv-scope-stg01[0].name
  principal  = databricks_service_principal.databricks_sp_stg_01[0].application_id
  permission = "READ"
}

resource "databricks_secret_acl" "job_runner_prod00" {
  count    = var.env == "prod" ? 1 : 0
  provider = databricks.prod-00

  scope      = databricks_secret_scope.kv-scope-prod00[0].name
  principal  = databricks_service_principal.databricks_sp_prod_00[0].application_id
  permission = "READ"
}
