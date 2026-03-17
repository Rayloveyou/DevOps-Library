locals {
  common = {
    project_id     = "notex-445302"
    env            = "prod"
    region         = "us-central1"
    project        = "notex"
    project_number = "436887198268"
  }
  chatwow = {
    project = "chatwow"
    env     = "prod"
  }
  corolla = {
    project = "corolla-yamaguchi"
    env     = "prod"
  }
  mut = {
    project = "mut"
    env     = "prod"
  }
  ubsecure = {
    project = "ubsecure"
    env     = "prod"
  }
  chartx = {
    project = "chartx"
    env     = "prod"
  }

  nextgroup = {
    project = "nextgroup"
    env     = "prod"
  }
  vyin = {
    project = "vyin"
    env     = "prod"
  }
  bsrfusion = {
    project = "bsrfusion"
    env     = "prod"
  }

  tag = {
    project = local.common.project
    env     = local.common.env
  }
  ssh_key    = "ubuntu:ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJtP+jt9zpEy0hK6Xbks5ksfeQ/HBM0y5GaK1jcYnOB2"
  sotatek_ip = ["14.224.130.250/32", "222.252.28.142/32", "123.24.142.251/32"]
}
