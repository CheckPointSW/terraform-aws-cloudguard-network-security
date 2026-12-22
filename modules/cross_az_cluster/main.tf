module "amis" {
  source = "../amis"

  version_license = var.gateway_version
  chkp_type = "gateway"
  custom_ami = var.custom_ami
}

module "common_permissive_sg" {
  count = var.existing_security_group_id == "" ? 1 : 0
  source = "../permissive_sg"
  security_rules = var.security_rules
  vpc_id = var.vpc_id
  resources_tag_name = var.resources_tag_name
  gateway_name = var.gateway_name
  product_code = module.amis.product_code
}

resource "aws_iam_instance_profile" "cluster_instance_profile" {
  path = "/"
  role = local.create_iam_role == 1 ? join("", module.cluster_iam_role.*.cluster_iam_role_name) : var.predefined_role
}

module "cluster_iam_role" {
  source = "../cluster_iam_role"
  count = local.create_iam_role
}

module "attach_cloudwatch_policy" {
  source = "../cloudwatch_policy"
  count = local.enable_cloudwatch_policy
  role = aws_iam_instance_profile.cluster_instance_profile.role
  tag_name = var.resources_tag_name != "" ? var.resources_tag_name : var.gateway_name
}

resource "aws_network_interface" "member_a_external_eni" {
  subnet_id = var.public_subnet_ids[0]
  security_groups = [var.existing_security_group_id == "" ? module.common_permissive_sg[0].permissive_sg_id : var.existing_security_group_id]
  description = "Member A external"
  source_dest_check = false
  private_ips_count = 1
  tags = {
    x-chkp-interface-type = "external"
    aws-apn-id = "pc:${module.amis.product_code}"
  }
}

resource "aws_network_interface" "member_b_external_eni" {
  subnet_id = var.public_subnet_ids[1]
  security_groups = [var.existing_security_group_id == "" ? module.common_permissive_sg[0].permissive_sg_id : var.existing_security_group_id]
  description = "Member B external"
  source_dest_check = false
  private_ips_count = 1
  tags = {
    x-chkp-interface-type = "external"
    aws-apn-id = "pc:${module.amis.product_code}"
  }
}

resource "aws_network_interface" "member_a_internal_eni" {
  subnet_id = var.private_subnet_ids[0]
  security_groups = [var.existing_security_group_id == "" ? module.common_permissive_sg[0].permissive_sg_id : var.existing_security_group_id]
  description = "Member A internal"
  source_dest_check = false
  tags = {
    x-chkp-interface-type = "internal"
    aws-apn-id = "pc:${module.amis.product_code}"
  }
}

resource "aws_network_interface" "member_b_internal_eni" {
  subnet_id = var.private_subnet_ids[1]
  security_groups = [var.existing_security_group_id == "" ? module.common_permissive_sg[0].permissive_sg_id : var.existing_security_group_id]
  description = "Member B internal"
  source_dest_check = false
  tags = {
    x-chkp-interface-type = "internal"
    aws-apn-id = "pc:${module.amis.product_code}"
  }
}

resource "aws_route" "internal_default_route" {
  count = local.internal_route_table_condition
  route_table_id = var.private_route_table
  lifecycle {
    ignore_changes = [network_interface_id,]
  }
  destination_cidr_block = "0.0.0.0/0"
  network_interface_id = aws_network_interface.member_a_internal_eni.id
}

resource "aws_route_table_association" "private_rtb_a" {
  count = local.internal_route_table_condition
  route_table_id = var.private_route_table
  subnet_id = var.private_subnet_ids[0]
}
resource "aws_route_table_association" "private_rtb_b" {
  count = local.internal_route_table_condition
  route_table_id = var.private_route_table
  subnet_id = var.private_subnet_ids[1]
}

resource "aws_launch_template" "member_a_launch_template" {
  depends_on = [
    aws_network_interface.member_a_external_eni,
    aws_network_interface.member_a_internal_eni
  ]
  instance_type = var.gateway_instance_type
  key_name = var.key_name
  image_id = module.amis.ami_id
  description = "Initial launch template version"
  tags = {
    aws-apn-id = "pc:${module.amis.product_code}"
  }

  iam_instance_profile {
    name = aws_iam_instance_profile.cluster_instance_profile.id
  }

  metadata_options {
    http_tokens = var.metadata_imdsv2_required ? "required" : "optional"
  }

  network_interfaces {
    network_interface_id = aws_network_interface.member_a_external_eni.id
    device_index = 0
  }
  network_interfaces {
    network_interface_id = aws_network_interface.member_a_internal_eni.id
    device_index = 1
  }
}

resource "aws_launch_template" "member_b_launch_template" {
  depends_on = [
    aws_network_interface.member_b_external_eni,
    aws_network_interface.member_b_internal_eni
  ]
  instance_type = var.gateway_instance_type
  key_name = var.key_name
  image_id = module.amis.ami_id
  description = "Initial launch template version"
  tags = {
    aws-apn-id = "pc:${module.amis.product_code}"
  }

  iam_instance_profile {
    name = aws_iam_instance_profile.cluster_instance_profile.id
  }

  metadata_options {
    http_tokens = var.metadata_imdsv2_required ? "required" : "optional"
  }

  network_interfaces {
    network_interface_id = aws_network_interface.member_b_external_eni.id
    device_index = 0
  }
  network_interfaces {
    network_interface_id = aws_network_interface.member_b_internal_eni.id
    device_index = 1
  }
}

resource "aws_instance" "member-a-instance" {
  depends_on = [
    aws_launch_template.member_a_launch_template,
    aws_vpc_endpoint.ec2
  ]

  launch_template {
    id = aws_launch_template.member_a_launch_template.id
    version = "$Latest"
  }

  disable_api_termination = var.disable_instance_termination

  tags = merge({
    Name = format("%s-Member-A",var.gateway_name),
    x-chkp-member-ips = format("public-ip=%s:external-private-ip=%s:internal-private-ip=%s",
      (var.allocate_public_IP ? aws_eip.member_a_eip[0].public_ip : ""), aws_network_interface.member_a_external_eni.private_ip,aws_network_interface.member_a_internal_eni.private_ip),
    x-chkp-cluster-ips = format("cluster-ip=%s:secondary-external-private-ip=%s",
      (var.allocate_public_IP ? aws_eip.cluster_eip[0].public_ip : ""), element(tolist(setsubtract(tolist(aws_network_interface.member_a_external_eni.private_ips), [aws_network_interface.member_a_external_eni.private_ip])), 0))
  }, var.instance_tags, {
    aws-apn-id = "pc:${module.amis.product_code}"
  })

  ebs_block_device {
    device_name = "/dev/xvda"
    volume_type = "gp2"
    volume_size = var.volume_size
    encrypted = local.volume_encryption_condition
    kms_key_id = local.volume_encryption_condition ? var.volume_encryption : ""
    tags = {
      aws-apn-id = "pc:${module.amis.product_code}"
    }
  }

  lifecycle {
    ignore_changes = [ebs_block_device, source_dest_check,]
  }

  user_data = templatefile("${path.module}/cluster_member_a_userdata.yaml", {
    // script's arguments
    Hostname = var.gateway_hostname,
    PasswordHash = local.gateway_password_hash_base64,
    MaintenanceModePassword = local.maintenance_mode_password_hash_base64
    AllowUploadDownload = var.allow_upload_download,
    EnableCloudWatch = var.enable_cloudwatch,
    NTPPrimary = var.primary_ntp,
    NTPSecondary = var.secondary_ntp,
    Shell = var.admin_shell,
    EnableInstanceConnect = var.enable_instance_connect,
    GatewayBootstrapScript = local.gateway_bootstrap_script64,
    SICKey = local.gateway_SICkey_base64,
    TokenA = var.memberAToken,
    MemberAPublicAddress =  (var.allocate_public_IP ? aws_eip.member_a_eip[0].public_ip : ""),
    PublicAddressCluster = (var.allocate_public_IP ? aws_eip.cluster_eip[0].public_ip : ""),
    MemberAPrivateAddressSecondary = length(tolist(aws_network_interface.member_a_external_eni.private_ips)) > 1 ? element(tolist(setsubtract(tolist(aws_network_interface.member_a_external_eni.private_ips), [aws_network_interface.member_a_external_eni.private_ip])), 0) : "",//extracting member's secondary ip which represent the cluster ip
    MemberBPrivateAddressCluster = aws_network_interface.member_b_internal_eni.private_ip,
    MemberBPrivateAddressSecondary =  length(tolist(aws_network_interface.member_b_external_eni.private_ips)) > 1 ? element(tolist(setsubtract(tolist(aws_network_interface.member_b_external_eni.private_ips), [aws_network_interface.member_b_external_eni.private_ip])), 0) : "",
    AllocateAddress = var.allocate_public_IP,
    OsVersion = local.version_split
  })
}

resource "aws_instance" "member-b-instance" {
  depends_on = [
    aws_launch_template.member_b_launch_template,
    aws_vpc_endpoint.ec2
  ]

  launch_template {
    id = aws_launch_template.member_b_launch_template.id
    version = "$Latest"
  }

  disable_api_termination = var.disable_instance_termination

  tags = merge({
    Name = format("%s-Member-B",var.gateway_name),
    x-chkp-member-ips = format("public-ip=%s:external-private-ip=%s:internal-private-ip=%s",
      (var.allocate_public_IP ? aws_eip.member_b_eip[0].public_ip : ""), aws_network_interface.member_b_external_eni.private_ip,aws_network_interface.member_b_internal_eni.private_ip),
    x-chkp-cluster-ips = format("cluster-ip=%s:secondary-external-private-ip=%s",
      (var.allocate_public_IP ? aws_eip.cluster_eip[0].public_ip : ""), element(tolist(setsubtract(tolist(aws_network_interface.member_b_external_eni.private_ips), [aws_network_interface.member_b_external_eni.private_ip])), 0))
  }, var.instance_tags, {
    aws-apn-id = "pc:${module.amis.product_code}"
  })

  ebs_block_device {
    device_name = "/dev/xvda"
    volume_type = "gp2"
    volume_size = var.volume_size
    encrypted = local.volume_encryption_condition
    kms_key_id = local.volume_encryption_condition ? var.volume_encryption : ""
    tags = {
      aws-apn-id = "pc:${module.amis.product_code}"
    }
  }
  lifecycle {
    ignore_changes = [ebs_block_device, source_dest_check,]
  }

  user_data = templatefile("${path.module}/cluster_member_b_userdata.yaml", {
    // script's arguments
    Hostname = var.gateway_hostname,
    PasswordHash = local.gateway_password_hash_base64,
    MaintenanceModePassword = local.maintenance_mode_password_hash_base64
    AllowUploadDownload = var.allow_upload_download,
    EnableCloudWatch = var.enable_cloudwatch,
    NTPPrimary = var.primary_ntp,
    NTPSecondary = var.secondary_ntp,
    Shell = var.admin_shell,
    EnableInstanceConnect = var.enable_instance_connect,
    GatewayBootstrapScript = local.gateway_bootstrap_script64,
    SICKey = local.gateway_SICkey_base64,
    TokenB = var.memberBToken,
    MemberBPublicAddress =  (var.allocate_public_IP ? aws_eip.member_b_eip[0].public_ip : ""),
    PublicAddressCluster=(var.allocate_public_IP ? aws_eip.cluster_eip[0].public_ip : ""),
    MemberBPrivateAddressSecondary =  length(tolist(aws_network_interface.member_b_external_eni.private_ips)) > 1 ? element(tolist(setsubtract(tolist(aws_network_interface.member_b_external_eni.private_ips), [aws_network_interface.member_b_external_eni.private_ip])), 0) : "", //extracting member's secondary ip which represent the member ip
    MemberAPrivateAddressCluster=aws_network_interface.member_a_internal_eni.private_ip,
    MemberAPrivateAddressSecondary = length(tolist(aws_network_interface.member_a_external_eni.private_ips)) > 1 ? element(tolist(setsubtract(tolist(aws_network_interface.member_a_external_eni.private_ips), [aws_network_interface.member_a_external_eni.private_ip])), 0) : "",
    AllocateAddress = var.allocate_public_IP,
    OsVersion = local.version_split
  })
}

resource "aws_eip" "cluster_eip" {
  count = var.allocate_public_IP ? 1 : 0
  tags = {
    aws-apn-id = "pc:${module.amis.product_code}"
  }
}
resource "aws_eip" "member_a_eip" {
  count = var.allocate_public_IP ? 1 : 0
  tags = {
    aws-apn-id = "pc:${module.amis.product_code}"
  }
}
resource "aws_eip" "member_b_eip" {
  count = var.allocate_public_IP ? 1 : 0
  tags = {
    aws-apn-id = "pc:${module.amis.product_code}"
  }
}

resource "aws_eip_association" "cluster_address_assoc" {
  count = var.allocate_public_IP ? 1 : 0
  depends_on = [aws_instance.member-a-instance]
  allocation_id = aws_eip.cluster_eip[0].id
  lifecycle {
    ignore_changes = [
      network_interface_id, private_ip_address
    ]
  }
  network_interface_id = aws_network_interface.member_a_external_eni.id
  private_ip_address =  length(tolist(aws_network_interface.member_a_external_eni.private_ips)) > 1 ? element(tolist(setsubtract(tolist(aws_network_interface.member_a_external_eni.private_ips), [aws_network_interface.member_a_external_eni.private_ip])), 0) : ""//extracting member's secondary ip which represent the cluster ip
}
resource "aws_eip_association" "member_a_address_assoc" {
  count = var.allocate_public_IP ? 1 : 0
  depends_on = [aws_instance.member-a-instance]
  allocation_id = aws_eip.member_a_eip[0].id
  network_interface_id = aws_network_interface.member_a_external_eni.id
  private_ip_address = aws_network_interface.member_a_external_eni.private_ip //primary
}
resource "aws_eip_association" "member_b_address_assoc" {
  count = var.allocate_public_IP ? 1 : 0
  depends_on = [aws_instance.member-b-instance]
  allocation_id = aws_eip.member_b_eip[0].id
  network_interface_id = aws_network_interface.member_b_external_eni.id
  private_ip_address = aws_network_interface.member_b_external_eni.private_ip //primary
}