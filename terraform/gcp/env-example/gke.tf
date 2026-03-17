module "gke" {
  source = "../../modules/gke"
  common = local.common
  # project              = local.common.project
  # region               = local.common.region
  # node_count_on_demand = var.node_count_on_demand
  # node_type_on_demand  = var.node_type_on_demand
  eso_namespace = "kube-system"
  eso_ksa_name = "notex-eso"
  vpc_network_self_link = module.vpc.self_link
  subnetwork_self_link  = module.vpc.private_subnet_self_link
  location              = local.common.region

  node_locations = ["us-central1-a", "us-central1-b", "us-central1-c", "us-central1-f"]
}
