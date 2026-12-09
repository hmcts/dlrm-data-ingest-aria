locals {
  resource_group_names        = ["network", "logic", "management", "logging", "runtimes", "storage", "external-storage", "metadata", "shared-integration", "shared-product", "di001", "di002", "dp001", "dp002"]
  ip_kit_resource_group_names = ["network", "logic", "main"]

  flattened_resource_groups = flatten([
    for lz_key, lz in var.landing_zones : [
      for rg in lz.use_microsoft_ip_kit_structure ? local.ip_kit_resource_group_names : local.resource_group_names : "ingest${lz_key}-${rg}-${var.env}"
    ]
  ])

  subnets = ["data-bricks-private", "data-bricks-product-private", "data-bricks-product-public", "data-bricks-public", "data-integration-001", "data-integration-002", "data-product-001", "data-product-002", "services"] #"services-mysql"
  flattened_subnets = flatten([
    for lz_key, lz in var.landing_zones : [
      for subnet in local.subnets : {
        name   = "ingest${lz_key}-${subnet}-${var.env}"
        lz_key = lz_key
      }
    ]
  ])

  # Function App 
  function_apps_base = [
    "af-sbails",
    "af-aplfpa",
    "af-apluta",
    "af-aplfta",
    "af-bails",
    "af-joh",
    "af-td",
    "af-jpet",
    "af-active-ccd",          # Active Azure Function APP
    "af-active-caselink-ccd", # Active Azure Function APP for case linking
    "af-active-cdam"          # Active Azure Function APP for CDAM
  ]


  flattened_function_apps = flatten([
    for lz_key, lz in var.landing_zones : [ # 00, 02 in sbox
      for app in local.function_apps_base :
      {
        base_name = app
        lz_key    = lz_key
        full_name = "${app}-${var.env}${lz_key}-uks-dlrm-01"
      }
    ]
  ])

  function_apps_by_key = {
    for app in local.flattened_function_apps :
    "${app.lz_key}-${app.base_name}" => app
  }

  schema_names = toset([
    "aria_bails",
    "aria_s_bails",
    "ariadm_arm_fta",
    "ariadm_arm_uta",
    "ariadm_arm_fpa",
    "ariadm_arm_td",
    "ariadm_arm_joh",
    "ariadm_arm_jpet",
    "ariadm_active_appeals",
    "ariadm_active_appeals_bronze_silver",
    "ariadm_active_appeals_cdam_html",
    "ariadm_active_appeals_bronze",
    "ariadm_active_appeals_silver",
    "appealsubmitted_gold",
    "audit",
    "awaitingrespondentevidencea_gold",
    "awaitingrespondentevidenceb_gold",
    "caseunderreview_gold",
    "decideda_gold",
    "decision_gold",
    "ftpasubmitteda_gold",
    "ftpasubmittedb_gold",
    "gold_payloads",
    "listing_gold",
    "paymentpending_gold",
    "prepareforhearing_gold",
    "decidedb_gold",
    "ended_gold",
    "ftpadecided_gold",
    "reasonsforappealsubmitted_gold",
    "remitted_gold",
    "ariadm_arm_appeals"
  ])
}
