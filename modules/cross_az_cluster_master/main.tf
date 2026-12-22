
// --- VPC ---
// Resolve the AWS Marketplace product code so VPC infrastructure can be
// PRM-tagged for revenue attribution.
module "amis" {
  source = "../amis"

  version_license = var.gateway_version
}

module "launch_vpc" {
  source = "../vpc"

  vpc_cidr = var.vpc_cidr
  public_subnets_map = var.public_subnets_map
  private_subnets_map = var.private_subnets_map
  subnets_bit_length = var.subnets_bit_length
  product_code = module.amis.product_code
  enable_dns_hostnames = var.allocate_public_IP ? null : true
  create_public_subnet_default_igw_route = var.allocate_public_IP
}

resource "aws_route_table" "private_subnet_rtb" {
  depends_on = [module.launch_vpc]
  vpc_id = module.launch_vpc.vpc_id
  tags = {
    Name = "Private Subnets Route Table"
    aws-apn-id = "pc:${module.amis.product_code}"
  }
}
resource "aws_route" "internal_default_route" {
  route_table_id = aws_route_table.private_subnet_rtb.id
  destination_cidr_block = "0.0.0.0/0"
  network_interface_id = module.launch_cluster_into_vpc.member_a_internal_eni

  lifecycle {
    ignore_changes = [network_interface_id]
  }
}

resource "aws_route_table_association" "private_rtb_to_private_subnets_a" {
  depends_on = [module.launch_vpc, aws_route_table.private_subnet_rtb]
  route_table_id = aws_route_table.private_subnet_rtb.id
  subnet_id = module.launch_vpc.private_subnets_ids_list[0]
}
resource "aws_route_table_association" "private_rtb_to_private_subnets_b" {
  depends_on = [module.launch_vpc, aws_route_table.private_subnet_rtb]
  route_table_id = aws_route_table.private_subnet_rtb.id
  subnet_id = module.launch_vpc.private_subnets_ids_list[1]
}

module "launch_cluster_into_vpc" {
  source = "../cross_az_cluster"


  allocate_public_IP = var.allocate_public_IP
  vpc_id = module.launch_vpc.vpc_id
  public_subnet_ids = module.launch_vpc.public_subnets_ids_list
  private_subnet_ids = module.launch_vpc.private_subnets_ids_list
  private_route_table = ""
  security_rules = var.security_rules
  gateway_name = var.gateway_name
  gateway_instance_type = var.gateway_instance_type
  key_name = var.key_name
  volume_size = var.volume_size
  volume_encryption = var.volume_encryption
  enable_instance_connect = var.enable_instance_connect
  disable_instance_termination = var.disable_instance_termination
  metadata_imdsv2_required = var.metadata_imdsv2_required
  instance_tags = var.instance_tags
  predefined_role = var.predefined_role
  gateway_version = var.gateway_version
  custom_ami = var.custom_ami
  admin_shell = var.admin_shell
  gateway_SICKey = var.gateway_SICKey
  memberAToken = var.memberAToken
  memberBToken = var.memberBToken
  gateway_password_hash = var.gateway_password_hash
  gateway_maintenance_mode_password_hash = var.gateway_maintenance_mode_password_hash
  resources_tag_name = var.resources_tag_name
  gateway_hostname = var.gateway_hostname
  allow_upload_download = var.allow_upload_download
  enable_cloudwatch = var.enable_cloudwatch
  gateway_bootstrap_script = var.gateway_bootstrap_script
  primary_ntp = var.primary_ntp
  secondary_ntp = var.secondary_ntp
  volume_type = var.volume_type
}
