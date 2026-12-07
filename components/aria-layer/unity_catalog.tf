provider "databricks" {
  alias      = "account"
  host       = "https://accounts.azuredatabricks.net"
  account_id = var.databricks_account_id
  auth_type  = "azure-cli"
}

data "databricks_metastore" "this" {
  count        = var.assign_account == "true" ? 1 : 0
  provider     = databricks.account
  metastore_id = var.metastore_id
}

resource "databricks_group" "aria_admins" {
  provider     = databricks.account
  display_name = "aria_admin_${var.env}"
}

data "databricks_user" "aria_admins" {
  provider = databricks.account

  for_each = toset(var.aria_uc_admins)

  user_name = each.value
}

resource "databricks_group_member" "aria_admins" {
  provider = databricks.account

  for_each = data.databricks_user.aria_admins

  group_id  = databricks_group.aria_admins.id
  member_id = each.value.id
}

data "databricks_service_principal" "ado_pipeline" {
  provider       = databricks.account
  application_id = data.azurerm_client_config.current.client_id
}

resource "databricks_group_member" "ado_pipeline_sp" {
  provider  = databricks.account
  group_id  = databricks_group.aria_admins.id
  member_id = data.databricks_service_principal.ado_pipeline.id
}

# Access connector
resource "azurerm_databricks_access_connector" "ext_access_connector" {
  for_each = var.landing_zones

  name                = "${var.env}${each.key}-ext-access-connector"
  resource_group_name = "ingest${each.key}-main-${var.env}"
  location            = data.azurerm_resource_group.lz["ingest${each.key}-main-${var.env}"].location

  identity {
    type = "SystemAssigned"
  }

  tags = module.ctags.common_tags
}

###############################sbox00#############################

##metastore assignment
resource "databricks_metastore_assignment" "workspace_00" {
  count    = var.env == "sbox" ? 1 : 0
  provider = databricks.account

  workspace_id = data.azurerm_databricks_workspace.db_ws["sbox-00"].workspace_id
  metastore_id = var.metastore_id

}


# Storage credential
resource "databricks_storage_credential" "external_sbox00" {
  count    = var.env == "sbox" ? 1 : 0
  provider = databricks.sbox-00
  name     = "aria_catalog_${var.env}00"

  azure_managed_identity {
    access_connector_id = azurerm_databricks_access_connector.ext_access_connector["00"].id
  }

  isolation_mode = "ISOLATION_MODE_ISOLATED"
  comment        = "Managed by TF"
}


# External location
resource "databricks_external_location" "landing_external_sbox00" {
  count    = var.env == "sbox" ? 1 : 0
  provider = databricks.sbox-00
  name     = "external_storage_aria_uc_${var.env}00"
  url = format(
    "abfss://%s@%s.dfs.core.windows.net/aria_uc",
    "landing",
    data.azurerm_storage_account.landing["00"].name
  )

  credential_name = databricks_storage_credential.external_sbox00[0].id

  comment        = "Managed by TF"
  isolation_mode = "ISOLATED"

  depends_on = [
    databricks_metastore_assignment.workspace_00
  ]
}

# Catalog
resource "databricks_catalog" "aria_catalog_sbox00" {
  count    = var.env == "sbox" ? 1 : 0
  provider = databricks.sbox-00

  name = "aria_${var.env}00"

  comment = "this catalog is managed by terraform"

  properties = {
    purpose = "Aria catalog for ${var.env}00"
  }

  storage_root = "abfss://landing@ingest00landing${var.env}.dfs.core.windows.net/aria_uc"

  isolation_mode = "ISOLATED"

  depends_on = [
    databricks_external_location.landing_external_sbox00
  ]
}

resource "databricks_schema" "aria_sbox00" {
  for_each = var.env == "sbox" ? local.schema_names : []

  provider     = databricks.sbox-00
  catalog_name = databricks_catalog.aria_catalog_sbox00[0].id
  name         = each.key
  comment      = "this database is managed by terraform"
  properties = {
    kind = "various"
  }
}

# Storage credential permissions
resource "databricks_grants" "storage_cred_grants_sbox00" {
  count    = var.env == "sbox" ? 1 : 0
  provider = databricks.sbox-00

  storage_credential = databricks_storage_credential.external_sbox00[0].id

  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "ALL_PRIVILEGES",
      "MANAGE"
    ]
  }
}

# External location permissions
resource "databricks_grants" "external_location_admin_grants_sbox00" {
  count    = var.env == "sbox" ? 1 : 0
  provider = databricks.sbox-00

  external_location = databricks_external_location.landing_external_sbox00[0].id

  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "ALL_PRIVILEGES",
      "MANAGE"
    ]
  }
}

# Catalog permissions
resource "databricks_grants" "sbox00_catalog" {
  count    = var.env == "sbox" ? 1 : 0
  provider = databricks.sbox-00
  catalog  = databricks_catalog.aria_catalog_sbox00[0].name
  grant {
    principal = data.azurerm_client_config.current.client_id

    privileges = [
      "USE_CATALOG",
      "CREATE_SCHEMA",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "SELECT",
      "MODIFY",
      "MANAGE",
      "BROWSE",
      "USE_SCHEMA",
      "CREATE_VOLUME",
      "READ_VOLUME",
      "WRITE_VOLUME"
    ]
  }
  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "USE_CATALOG",
      "CREATE_SCHEMA",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "SELECT",
      "MANAGE",
      "MODIFY",
      "BROWSE",
      "USE_SCHEMA",
      "CREATE_VOLUME",
      "READ_VOLUME",
      "WRITE_VOLUME"
    ]
  }
}

##assign permissions for user to create external location on the metastore
resource "databricks_grants" "metastore_sbox00" {
  count     = var.env == "sbox" ? 1 : 0
  provider  = databricks.sbox-00
  metastore = var.metastore_id

  grant {
    principal = data.azurerm_client_config.current.client_id

    privileges = [
      "CREATE_CATALOG",
      "CREATE_EXTERNAL_LOCATION"
    ]
  }

  depends_on = [
    databricks_metastore_assignment.workspace_00
  ]
}

resource "databricks_grants" "schema_grants" {
  for_each = var.env == "sbox" ? databricks_schema.aria_sbox00 : {}

  provider = databricks.sbox-00

  schema = "${databricks_catalog.aria_catalog_sbox00[0].name}.${each.value.name}"

  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "USE_SCHEMA",
      "MANAGE",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "MODIFY",
      "SELECT"
    ]
  }

  grant {
    principal = data.azurerm_client_config.current.client_id

    privileges = [
      "USE_SCHEMA",
      "MANAGE",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "MODIFY",
      "SELECT"
    ]
  }
}

resource "databricks_volume" "databricks_packages_volume_sbox00" {
  count = var.env == "sbox" ? 1 : 0

  provider = databricks.sbox-00

  name         = "packages"
  catalog_name = databricks_catalog.aria_catalog_sbox00[0].name
  schema_name  = databricks_schema.aria_sbox00["ariadm_active_appeals"].name
  volume_type  = "MANAGED"
  comment      = "this volume is managed by terraform"

  depends_on = [
    databricks_grants.sbox00_catalog
  ]
}

#############################stg00#############################

##metastore assignment
resource "databricks_metastore_assignment" "workspace_stg00" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.account

  workspace_id = data.azurerm_databricks_workspace.db_ws["stg-00"].workspace_id
  metastore_id = var.metastore_id
}

# Storage credential
resource "databricks_storage_credential" "external_stg00" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-00
  name     = "aria_catalog_${var.env}00"

  azure_managed_identity {
    access_connector_id = azurerm_databricks_access_connector.ext_access_connector["00"].id
  }

  isolation_mode = "ISOLATION_MODE_ISOLATED"
  comment        = "Managed by TF"
}


# External location
resource "databricks_external_location" "landing_external_stg00" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-00
  name     = "external_storage_aria_uc_${var.env}00"
  url = format(
    "abfss://%s@%s.dfs.core.windows.net/aria_uc",
    "landing",
    data.azurerm_storage_account.landing["00"].name
  )

  credential_name = databricks_storage_credential.external_stg00[0].id

  comment        = "Managed by TF"
  isolation_mode = "ISOLATED"

  depends_on = [
    databricks_metastore_assignment.workspace_stg00
  ]
}

# Catalog
resource "databricks_catalog" "aria_catalog_stg00" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-00

  name = "aria_${var.env}00"

  comment = "this catalog is managed by terraform"

  properties = {
    purpose = "Aria catalog for ${var.env}00"
  }

  storage_root = "abfss://landing@ingest00landing${var.env}.dfs.core.windows.net/aria_uc"

  isolation_mode = "ISOLATED"

  depends_on = [
    databricks_external_location.landing_external_stg00
  ]
}

resource "databricks_schema" "aria_stg00" {
  for_each = var.env == "stg" ? local.schema_names : []

  provider     = databricks.stg-00
  catalog_name = databricks_catalog.aria_catalog_stg00[0].id
  name         = each.key
  comment      = "this database is managed by terraform"
  properties = {
    kind = "various"
  }
}

# Storage credential permissions
resource "databricks_grants" "storage_cred_grants_stg00" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-00

  storage_credential = databricks_storage_credential.external_stg00[0].id

  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "ALL_PRIVILEGES",
      "MANAGE"
    ]
  }
}

# External location permissions
resource "databricks_grants" "external_location_admin_grants_stg00" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-00

  external_location = databricks_external_location.landing_external_stg00[0].id

  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "ALL_PRIVILEGES",
      "MANAGE"
    ]
  }
}

# Catalog permissions
resource "databricks_grants" "stg00_catalog" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-00
  catalog  = databricks_catalog.aria_catalog_stg00[0].name
  grant {
    principal = data.azurerm_client_config.current.client_id

    privileges = [
      "USE_CATALOG",
      "CREATE_SCHEMA",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "SELECT",
      "MODIFY",
      "MANAGE",
      "BROWSE",
      "USE_SCHEMA",
      "CREATE_VOLUME",
      "READ_VOLUME",
      "WRITE_VOLUME"
    ]
  }
  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "USE_CATALOG",
      "CREATE_SCHEMA",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "SELECT",
      "MANAGE",
      "MODIFY",
      "BROWSE",
      "USE_SCHEMA",
      "CREATE_VOLUME",
      "READ_VOLUME",
      "WRITE_VOLUME"
    ]
  }
}

##assign permissions for user to create external location on the metastore
resource "databricks_grants" "metastore_stg00" {
  count     = var.env == "stg" ? 1 : 0
  provider  = databricks.stg-00
  metastore = var.metastore_id

  grant {
    principal = data.azurerm_client_config.current.client_id

    privileges = [
      "CREATE_CATALOG",
      "CREATE_EXTERNAL_LOCATION"
    ]
  }

  depends_on = [
    databricks_metastore_assignment.workspace_stg00
  ]
}

resource "databricks_grants" "schema_grants_stg00" {
  for_each = var.env == "stg" ? databricks_schema.aria_stg00 : {}
  provider = databricks.stg-00

  schema = "${databricks_catalog.aria_catalog_stg00[0].name}.${each.value.name}"

  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "USE_SCHEMA",
      "MANAGE",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "MODIFY",
      "SELECT"
    ]
  }

  grant {
    principal = data.azurerm_client_config.current.client_id

    privileges = [
      "USE_SCHEMA",
      "MANAGE",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "MODIFY",
      "SELECT"
    ]
  }
}

resource "databricks_volume" "databricks_packages_volume_stg00" {
  count = var.env == "stg" ? 1 : 0

  provider = databricks.stg-00

  name         = "packages"
  catalog_name = databricks_catalog.aria_catalog_stg00[0].name
  schema_name  = databricks_schema.aria_stg00["ariadm_active_appeals"].name
  volume_type  = "MANAGED"
  comment      = "this volume is managed by terraform"

  depends_on = [
    databricks_grants.stg00_catalog
  ]
}

###############################stg01#############################

##metastore assignment
resource "databricks_metastore_assignment" "workspace_stg01" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.account

  workspace_id = data.azurerm_databricks_workspace.db_ws["stg-01"].workspace_id
  metastore_id = var.metastore_id
}

# Storage credential
resource "databricks_storage_credential" "external_stg01" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-01
  name     = "aria_catalog_${var.env}01"

  azure_managed_identity {
    access_connector_id = azurerm_databricks_access_connector.ext_access_connector["01"].id
  }

  isolation_mode = "ISOLATION_MODE_ISOLATED"
  comment        = "Managed by TF"
}


# External location
resource "databricks_external_location" "landing_external_stg01" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-01
  name     = "external_storage_aria_uc_${var.env}01"
  url = format(
    "abfss://%s@%s.dfs.core.windows.net/aria_uc",
    "landing",
    data.azurerm_storage_account.landing["01"].name
  )

  credential_name = databricks_storage_credential.external_stg01[0].id

  comment        = "Managed by TF"
  isolation_mode = "ISOLATED"

  depends_on = [
    databricks_metastore_assignment.workspace_stg01
  ]
}

# Catalog
resource "databricks_catalog" "aria_catalog_stg01" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-01

  name = "aria_${var.env}01"

  comment = "this catalog is managed by terraform"

  properties = {
    purpose = "Aria catalog for ${var.env}01"
  }

  storage_root = "abfss://landing@ingest01landing${var.env}.dfs.core.windows.net/aria_uc"

  isolation_mode = "ISOLATED"

  depends_on = [
    databricks_external_location.landing_external_stg01
  ]
}

resource "databricks_schema" "aria_stg01" {
  for_each = var.env == "stg" ? local.schema_names : []

  provider     = databricks.stg-01
  catalog_name = databricks_catalog.aria_catalog_stg01[0].id
  name         = each.key
  comment      = "this database is managed by terraform"
  properties = {
    kind = "various"
  }
}

# Storage credential permissions
resource "databricks_grants" "storage_cred_grants_stg01" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-01

  storage_credential = databricks_storage_credential.external_stg01[0].id

  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "ALL_PRIVILEGES",
      "MANAGE"
    ]
  }
}

# External location permissions
resource "databricks_grants" "external_location_admin_grants_stg01" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-01

  external_location = databricks_external_location.landing_external_stg01[0].id

  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "ALL_PRIVILEGES",
      "MANAGE"
    ]
  }
}

# Catalog permissions
resource "databricks_grants" "stg01_catalog" {
  count    = var.env == "stg" ? 1 : 0
  provider = databricks.stg-01
  catalog  = databricks_catalog.aria_catalog_stg01[0].name
  grant {
    principal = data.azurerm_client_config.current.client_id

    privileges = [
      "USE_CATALOG",
      "CREATE_SCHEMA",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "SELECT",
      "MODIFY",
      "MANAGE",
      "BROWSE",
      "USE_SCHEMA",
      "CREATE_VOLUME",
      "READ_VOLUME",
      "WRITE_VOLUME"
    ]
  }
  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "USE_CATALOG",
      "CREATE_SCHEMA",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "SELECT",
      "MANAGE",
      "MODIFY",
      "BROWSE",
      "USE_SCHEMA",
      "CREATE_VOLUME",
      "READ_VOLUME",
      "WRITE_VOLUME"
    ]
  }
}

##assign permissions for user to create external location on the metastore
resource "databricks_grants" "metastore_stg01" {
  count     = var.env == "stg" ? 1 : 0
  provider  = databricks.stg-01
  metastore = var.metastore_id

  grant {
    principal = data.azurerm_client_config.current.client_id

    privileges = [
      "CREATE_CATALOG",
      "CREATE_EXTERNAL_LOCATION"
    ]
  }

  depends_on = [
    databricks_metastore_assignment.workspace_stg01
  ]
}

resource "databricks_grants" "schema_grants_stg01" {
  for_each = var.env == "stg" ? databricks_schema.aria_stg01 : {}
  provider = databricks.stg-01

  schema = "${databricks_catalog.aria_catalog_stg01[0].name}.${each.value.name}"

  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "USE_SCHEMA",
      "MANAGE",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "MODIFY",
      "SELECT"
    ]
  }

  grant {
    principal = data.azurerm_client_config.current.client_id

    privileges = [
      "USE_SCHEMA",
      "MANAGE",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "MODIFY",
      "SELECT"
    ]
  }
}

resource "databricks_volume" "databricks_packages_volume_stg01" {
  count = var.env == "stg" ? 1 : 0

  provider = databricks.stg-01

  name         = "packages"
  catalog_name = databricks_catalog.aria_catalog_stg01[0].name
  schema_name  = databricks_schema.aria_stg01["ariadm_active_appeals"].name
  volume_type  = "MANAGED"
  comment      = "this volume is managed by terraform"

  depends_on = [
    databricks_grants.stg01_catalog
  ]
}

########################prod00########################

##metastore assignment
resource "databricks_metastore_assignment" "workspace_prod00" {
  count    = var.env == "prod" ? 1 : 0
  provider = databricks.account

  workspace_id = data.azurerm_databricks_workspace.db_ws["prod-00"].workspace_id
  metastore_id = var.metastore_id
}

# Storage credential
resource "databricks_storage_credential" "external_prod00" {
  count    = var.env == "prod" ? 1 : 0
  provider = databricks.prod-00
  name     = "aria_catalog_${var.env}00"

  azure_managed_identity {
    access_connector_id = azurerm_databricks_access_connector.ext_access_connector["00"].id
  }

  isolation_mode = "ISOLATION_MODE_ISOLATED"
  comment        = "Managed by TF"
}


# External location
resource "databricks_external_location" "landing_external_prod00" {
  count    = var.env == "prod" ? 1 : 0
  provider = databricks.prod-00
  name     = "external_storage_aria_uc_${var.env}00"
  url = format(
    "abfss://%s@%s.dfs.core.windows.net/aria_uc",
    "landing",
    data.azurerm_storage_account.landing["00"].name
  )

  credential_name = databricks_storage_credential.external_prod00[0].id

  comment        = "Managed by TF"
  isolation_mode = "ISOLATED"

  depends_on = [
    databricks_metastore_assignment.workspace_prod00
  ]
}

# Catalog
resource "databricks_catalog" "aria_catalog_prod00" {
  count    = var.env == "prod" ? 1 : 0
  provider = databricks.prod-00

  name = "aria_${var.env}00"

  comment = "this catalog is managed by terraform"

  properties = {
    purpose = "Aria catalog for ${var.env}00"
  }

  storage_root = "abfss://landing@ingest00landing${var.env}.dfs.core.windows.net/aria_uc"

  isolation_mode = "ISOLATED"

  depends_on = [
    databricks_external_location.landing_external_prod00
  ]
}

resource "databricks_schema" "aria_prod00" {
  for_each = var.env == "prod" ? local.schema_names : []
  provider = databricks.prod-00

  catalog_name = databricks_catalog.aria_catalog_prod00[0].id
  name         = each.key
  comment      = "this database is managed by terraform"
  properties = {
    kind = "various"
  }
}

# Storage credential permissions
resource "databricks_grants" "storage_cred_grants_prod00" {
  count    = var.env == "prod" ? 1 : 0
  provider = databricks.prod-00

  storage_credential = databricks_storage_credential.external_prod00[0].id

  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "ALL_PRIVILEGES",
      "MANAGE"
    ]
  }
}

# External location permissions
resource "databricks_grants" "external_location_admin_grants_prod00" {
  count    = var.env == "prod" ? 1 : 0
  provider = databricks.prod-00

  external_location = databricks_external_location.landing_external_prod00[0].id

  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "ALL_PRIVILEGES",
      "MANAGE"
    ]
  }
}

# Catalog permissions
resource "databricks_grants" "prod00_catalog" {
  count    = var.env == "prod" ? 1 : 0
  provider = databricks.prod-00
  catalog  = databricks_catalog.aria_catalog_prod00[0].name
  grant {
    principal = data.azurerm_client_config.current.client_id

    privileges = [
      "USE_CATALOG",
      "CREATE_SCHEMA",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "SELECT",
      "MODIFY",
      "MANAGE",
      "BROWSE",
      "USE_SCHEMA",
      "CREATE_VOLUME",
      "READ_VOLUME",
      "WRITE_VOLUME"
    ]
  }
  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "USE_CATALOG",
      "CREATE_SCHEMA",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "SELECT",
      "MANAGE",
      "MODIFY",
      "BROWSE",
      "USE_SCHEMA",
      "CREATE_VOLUME",
      "READ_VOLUME",
      "WRITE_VOLUME"
    ]
  }
}

##assign permissions for user to create external location on the metastore
resource "databricks_grants" "metastore_prod00" {
  count     = var.env == "prod" ? 1 : 0
  provider  = databricks.prod-00
  metastore = var.metastore_id

  grant {
    principal = data.azurerm_client_config.current.client_id

    privileges = [
      "CREATE_CATALOG",
      "CREATE_EXTERNAL_LOCATION"
    ]
  }
}

resource "databricks_grants" "schema_grants_prod00" {
  for_each = var.env == "prod" ? databricks_schema.aria_prod00 : {}

  provider = databricks.prod-00

  schema = "${databricks_catalog.aria_catalog_prod00[0].name}.${each.value.name}"

  grant {
    principal = databricks_group.aria_admins.display_name

    privileges = [
      "USE_SCHEMA",
      "MANAGE",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "MODIFY",
      "SELECT"
    ]
  }

  grant {
    principal = data.azurerm_client_config.current.client_id

    privileges = [
      "USE_SCHEMA",
      "MANAGE",
      "CREATE_TABLE",
      "CREATE_MATERIALIZED_VIEW",
      "MODIFY",
      "SELECT"
    ]
  }
}

resource "databricks_volume" "databricks_packages_volume_prod00" {
  count = var.env == "prod" ? 1 : 0

  provider = databricks.prod-00

  name         = "packages"
  catalog_name = databricks_catalog.aria_catalog_prod00[0].name
  schema_name  = databricks_schema.aria_prod00["ariadm_active_appeals"].name
  volume_type  = "MANAGED"
  comment      = "this volume is managed by terraform"

  depends_on = [
    databricks_grants.prod00_catalog
  ]
}
