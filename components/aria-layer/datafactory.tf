data "azurerm_data_factory" "integration_adf" {
  for_each = var.landing_zones

  name                = "ingest${each.key}-integration-dataFactory001-${var.env}"
  resource_group_name = "ingest${each.key}-main-${var.env}"
}

resource "azurerm_role_assignment" "adf_external_reader" {
  for_each = var.landing_zones

  scope                = data.azurerm_storage_account.external[each.key].id
  role_definition_name = "Storage Blob Data Reader"
  principal_id         = data.azurerm_data_factory.integration_adf[each.key].identity[0].principal_id
}

resource "azurerm_data_factory_managed_private_endpoint" "adf_external_blob" {
  for_each = var.landing_zones

  name               = "ingest${each.key}-integration-dataFactory001-external-blob-${var.env}"
  data_factory_id    = data.azurerm_data_factory.integration_adf[each.key].id
  target_resource_id = data.azurerm_storage_account.external[each.key].id
  subresource_name   = "blob"
}

resource "azurerm_data_factory_managed_private_endpoint" "adf_external_dfs" {
  for_each = var.landing_zones

  name               = "ingest${each.key}-integration-dataFactory001-external-dfs-${var.env}"
  data_factory_id    = data.azurerm_data_factory.integration_adf[each.key].id
  target_resource_id = data.azurerm_storage_account.external[each.key].id
  subresource_name   = "dfs"
}
