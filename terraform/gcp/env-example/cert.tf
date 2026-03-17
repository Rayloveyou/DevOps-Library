resource "google_certificate_manager_dns_authorization" "global" {
  name        = "${local.common.project}-dnsauth-global"
  description = "The default dns auth"
  domain      = "notexapp.com"
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate" "root_cert_global" {
  name        = "${local.common.project}-rootcert-global"
  description = "The wildcard cert"
  managed {
    domains = ["notexapp.com", "*.notexapp.com"]
    dns_authorizations = [
      google_certificate_manager_dns_authorization.global.id
    ]
  }
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate_map" "certificate_map" {
  name        = "${local.common.project}-certmap"
  description = "notexapp.com certificate map"
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate_map_entry" "first_entry" {
  name        = "${local.common.project}-first-entry"
  description = "${local.common.project} certificate map entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.root_cert_global.id]
  hostname     = "notexapp.com"
}

resource "google_certificate_manager_certificate_map_entry" "wildcard" {
  name        = "${local.common.project}-wildcard-entry"
  description = "${local.common.project} certificate map entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.root_cert_global.id]
  hostname     = "*.notexapp.com"
}



############################## AI REBORN CERT ######################################
resource "google_certificate_manager_dns_authorization" "ai_reborn" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-ai-reborn-dnsauth"
  description = "ai-reborn dns auth"
  domain      = "ai-reborn.jp"
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate" "ai_reborn_root_cert_global" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-rootcert-global"
  description = "The wildcard cert"
  managed {
    domains = ["*.ai-reborn.jp"]
    dns_authorizations = [
      google_certificate_manager_dns_authorization.ai_reborn.id
    ]
  }
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate_map_entry" "ai_reborn_wildcard" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-ai-reborn-wildcard-entry"
  description = "${local.chatwow.project}-${local.chatwow.env} certificate map entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.ai_reborn_root_cert_global.id]
  hostname     = "*.ai-reborn.jp"
}

############################## CHAT WOW CERT ######################################
resource "google_certificate_manager_dns_authorization" "chat_wow" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-chatwow-dnsauth"
  description = "chat wow dns auth"
  domain      = "chatwow.co"
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate" "chat_wow_root_cert_global" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-chatwow-co-rootcert-global"
  description = "The wildcard cert"
  managed {
    domains = ["chatwow.co", "*.chatwow.co"]
    dns_authorizations = [
      google_certificate_manager_dns_authorization.chat_wow.id
    ]
  }
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate_map_entry" "chat_wow_wildcard" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-wildcard-entry"
  description = "${local.chatwow.project}-${local.chatwow.env} certificate map entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.chat_wow_root_cert_global.id]
  hostname     = "*.chatwow.co"
}

resource "google_certificate_manager_certificate_map_entry" "chatwow_root_entry" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-chatwow-root-entry"
  description = "${local.chatwow.project}-${local.chatwow.env} certificate root entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.chat_wow_root_cert_global.id]
  hostname     = "chatwow.co"
}

############################## COROLLA YAMAGUCHI CERT ######################################
resource "google_certificate_manager_dns_authorization" "corolla_yamaguchi" {
  name        = "${local.corolla.project}-${local.corolla.env}-dnsauth"
  description = "corolla-yamaguchi dns auth"
  domain      = "corolla-yamaguchi.com"
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate" "corolla_yamaguchi_root_cert_global" {
  name        = "${local.corolla.project}-${local.corolla.env}-rootcert-global"
  description = "The wildcard cert"
  managed {
    domains = ["corolla-yamaguchi.com", "*.corolla-yamaguchi.com"]
    dns_authorizations = [
      google_certificate_manager_dns_authorization.corolla_yamaguchi.id
    ]
  }
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate_map_entry" "corolla_yamaguchi_root_entry" {
  name        = "${local.corolla.project}-${local.corolla.env}-root-entry"
  description = "${local.corolla.project}-${local.corolla.env} certificate map root entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.corolla_yamaguchi_root_cert_global.id]
  hostname     = "corolla-yamaguchi.com"
}

resource "google_certificate_manager_certificate_map_entry" "corolla_yamaguchi_wildcard" {
  name        = "${local.corolla.project}-${local.corolla.env}-wildcard-entry"
  description = "${local.corolla.project}-${local.corolla.env} certificate map wildcard entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.corolla_yamaguchi_root_cert_global.id]
  hostname     = "*.corolla-yamaguchi.com"
}

############################## MUT CERT ######################################
resource "google_certificate_manager_dns_authorization" "mut" {
  name        = "${local.mut.project}-${local.mut.env}-dnsauth"
  description = "mut.co.jp dns auth"
  domain      = "mut.co.jp"
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate" "mut_root_cert_global" {
  name        = "${local.mut.project}-${local.mut.env}-rootcert-global"
  description = "The wildcard cert"
  managed {
    domains = ["mut.co.jp", "*.mut.co.jp"]
    dns_authorizations = [
      google_certificate_manager_dns_authorization.mut.id
    ]
  }
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate_map_entry" "mut_root_entry" {
  name        = "${local.mut.project}-${local.mut.env}-root-entry"
  description = "${local.mut.project}-${local.mut.env} certificate map root entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.mut_root_cert_global.id]
  hostname     = "mut.co.jp"
}

resource "google_certificate_manager_certificate_map_entry" "mut_wildcard" {
  name        = "${local.mut.project}-${local.mut.env}-wildcard-entry"
  description = "${local.mut.project}-${local.mut.env} certificate map wildcard entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.mut_root_cert_global.id]
  hostname     = "*.mut.co.jp"
}

############################## *.ubsecure.chatwow.co CERT ######################################
resource "google_certificate_manager_dns_authorization" "ubsecure" {
  name        = "${local.ubsecure.project}-${local.ubsecure.env}-dnsauth"
  description = "ubsecure.co.jp dns auth"
  domain      = "ubsecure.chatwow.co"
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate" "ubsecure_root_cert_global" {
  name        = "${local.ubsecure.project}-${local.ubsecure.env}-rootcert-global"
  description = "The wildcard cert"
  managed {
    domains = ["ubsecure.chatwow.co", "*.ubsecure.chatwow.co"]
    dns_authorizations = [
      google_certificate_manager_dns_authorization.ubsecure.id
    ]
  }
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate_map_entry" "ubsecure_root_entry" {
  name        = "${local.ubsecure.project}-${local.ubsecure.env}-root-entry"
  description = "${local.ubsecure.project}-${local.ubsecure.env} certificate map root entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.ubsecure_root_cert_global.id]
  hostname     = "ubsecure.chatwow.co"
}

resource "google_certificate_manager_certificate_map_entry" "ubsecure_wildcard" {
  name        = "${local.ubsecure.project}-${local.ubsecure.env}-wildcard-entry"
  description = "${local.ubsecure.project}-${local.ubsecure.env} certificate map wildcard entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.ubsecure_root_cert_global.id]
  hostname     = "*.ubsecure.chatwow.co"
}

############################## CHARTX CERT ######################################
resource "google_certificate_manager_dns_authorization" "chartx" {
  name        = "${local.chartx.project}-${local.chartx.env}-dnsauth"
  description = "chartx.jp dns auth"
  domain      = "chartx.jp"
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate" "chartx_root_cert_global" {
  name        = "${local.chartx.project}-${local.chartx.env}-rootcert-global"
  description = "The wildcard cert"
  managed {
    domains = ["chartx.jp", "*.chartx.jp"]
    dns_authorizations = [
      google_certificate_manager_dns_authorization.chartx.id
    ]
  }
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate_map_entry" "chartx_root_entry" {
  name        = "${local.chartx.project}-${local.chartx.env}-root-entry"
  description = "${local.chartx.project}-${local.chartx.env} certificate map root entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.chartx_root_cert_global.id]
  hostname     = "chartx.jp"
}

resource "google_certificate_manager_certificate_map_entry" "chartx_wildcard" {
  name        = "${local.chartx.project}-${local.chartx.env}-wildcard-entry"
  description = "${local.chartx.project}-${local.chartx.env} certificate map wildcard entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.chartx_root_cert_global.id]
  hostname     = "*.chartx.jp"
}

output "record_name_to_insert_global" {
  value = google_certificate_manager_dns_authorization.global.dns_resource_record.0.name
}

output "record_data_to_insert_global" {
  value = google_certificate_manager_dns_authorization.global.dns_resource_record.0.data
}



################################ Sotaagent CERT ######################################
resource "google_certificate_manager_dns_authorization" "sotaagents" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-sotaagents-dnsauth"
  description = "sotaagents.ai dns auth"
  domain      = "sotaagents.ai"
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate" "sotaagents_root_cert_global" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-sotaagents-co-rootcert-global"
  description = "The wildcard cert"
  managed {
    domains = ["sotaagents.ai", "*.sotaagents.ai"]
    dns_authorizations = [
      google_certificate_manager_dns_authorization.sotaagents.id
    ]
  }
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate_map_entry" "sotaagents_wildcard" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-sotaagents-wildcard-entry"
  description = "${local.chatwow.project}-${local.chatwow.env} certificate map entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.sotaagents_root_cert_global.id]
  hostname     = "*.sotaagents.ai"
}

resource "google_certificate_manager_certificate_map_entry" "sotaagents_root_entry" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-sotaagents-root-entry"
  description = "${local.chatwow.project}-${local.chatwow.env} certificate root entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.sotaagents_root_cert_global.id]
  hostname     = "sotaagents.ai"
}


################################ apa.ne.jp CERT ######################################
resource "google_certificate_manager_dns_authorization" "apa_ne_jp" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-apa-ne-jp-dnsauth"
  description = "apa.ne.jp dns auth"
  domain      = "apa.ne.jp"
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate" "apa_ne_jp_root_cert_global" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-apa-ne-jp-global"
  description = "The wildcard cert"
  managed {
    domains = ["apa.ne.jp", "*.apa.ne.jp"]
    dns_authorizations = [
      google_certificate_manager_dns_authorization.apa_ne_jp.id
    ]
  }
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate_map_entry" "apa_ne_jp_wildcard" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-apa-ne-jp-wildcard-entry"
  description = "${local.chatwow.project}-${local.chatwow.env} certificate map entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.apa_ne_jp_root_cert_global.id]
  hostname     = "*.apa.ne.jp"
}

resource "google_certificate_manager_certificate_map_entry" "apa_ne_jp_root_entry" {
  name        = "${local.chatwow.project}-${local.chatwow.env}-apa-ne-jp-root-entry"
  description = "${local.chatwow.project}-${local.chatwow.env} certificate root entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.apa_ne_jp_root_cert_global.id]
  hostname     = "apa.ne.jp"
}

############################## NEXTGROUP.JP CERT ######################################
resource "google_certificate_manager_dns_authorization" "nextgroup" {
  name        = "${local.nextgroup.project}-${local.nextgroup.env}-dnsauth"
  description = "nextgroup.jp dns auth"
  domain      = "nextgroup.jp"
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate" "nextgroup_root_cert_global" {
  name        = "${local.nextgroup.project}-${local.nextgroup.env}-rootcert-global"
  description = "The wildcard cert"
  managed {
    domains = ["nextgroup.jp", "*.nextgroup.jp"]
    dns_authorizations = [
      google_certificate_manager_dns_authorization.nextgroup.id
    ]
  }
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate_map_entry" "nextgroup_root_entry" {
  name        = "${local.nextgroup.project}-${local.nextgroup.env}-root-entry"
  description = "${local.nextgroup.project}-${local.nextgroup.env} certificate map root entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.nextgroup_root_cert_global.id]
  hostname     = "nextgroup.jp"
}

resource "google_certificate_manager_certificate_map_entry" "nextgroup_wildcard" {
  name        = "${local.nextgroup.project}-${local.nextgroup.env}-wildcard-entry"
  description = "${local.nextgroup.project}-${local.nextgroup.env} certificate map wildcard entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.nextgroup_root_cert_global.id]
  hostname     = "*.nextgroup.jp"
}

############################## VBBS.VYIN.CHAT CERT ######################################
resource "google_certificate_manager_certificate" "vbbs_vyin_chat_cert" {
  name = "${local.vyin.project}-${local.vyin.env}-vbbs-cert"

  managed {
    domains = ["vbbs.vyin.chat"]
  }
}

resource "google_certificate_manager_certificate_map_entry" "vbbs_vyin_chat_entry" {
  name        = "${local.vyin.project}-${local.vyin.env}-vbbs-entry"
  description = "${local.vyin.project}-${local.vyin.env} certificate map entry for vbbs.vyin.chat"
  map         = google_certificate_manager_certificate_map.certificate_map.name

  labels = {
    "terraform" = "true"
  }

  certificates = [google_certificate_manager_certificate.vbbs_vyin_chat_cert.id]
  hostname     = "vbbs.vyin.chat"
}

############################## BSRFUSION.COM CERT ######################################
resource "google_certificate_manager_dns_authorization" "bsrfusion" {
  name        = "${local.bsrfusion.project}-${local.bsrfusion.env}-dnsauth"
  description = "bsrfusion.com dns auth"
  domain      = "bsrfusion.com"
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate" "bsrfusion_root_cert_global" {
  name        = "${local.bsrfusion.project}-${local.bsrfusion.env}-rootcert-global"
  description = "The wildcard cert"
  managed {
    domains = ["bsrfusion.com", "*.bsrfusion.com"]
    dns_authorizations = [
      google_certificate_manager_dns_authorization.bsrfusion.id
    ]
  }
  labels = {
    "terraform" : true
  }
}

resource "google_certificate_manager_certificate_map_entry" "bsrfusion_root_entry" {
  name        = "${local.bsrfusion.project}-${local.bsrfusion.env}-root-entry"
  description = "${local.bsrfusion.project}-${local.bsrfusion.env} certificate map root entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.bsrfusion_root_cert_global.id]
  hostname     = "bsrfusion.com"
}

resource "google_certificate_manager_certificate_map_entry" "bsrfusion_wildcard" {
  name        = "${local.bsrfusion.project}-${local.bsrfusion.env}-wildcard-entry"
  description = "${local.bsrfusion.project}-${local.bsrfusion.env} certificate map wildcard entry"
  map         = google_certificate_manager_certificate_map.certificate_map.name
  labels = {
    "terraform" : true
  }
  certificates = [google_certificate_manager_certificate.bsrfusion_root_cert_global.id]
  hostname     = "*.bsrfusion.com"
}
