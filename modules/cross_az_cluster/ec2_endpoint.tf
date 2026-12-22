locals {
  create_ec2_vpc_endpoint   = !var.allocate_public_IP
  gateway_security_group_id = var.existing_security_group_id != "" ? var.existing_security_group_id : module.common_permissive_sg[0].permissive_sg_id
}

data "aws_region" "current" {
  count = local.create_ec2_vpc_endpoint ? 1 : 0
}

resource "aws_security_group" "ec2_endpoint" {
  count       = local.create_ec2_vpc_endpoint ? 1 : 0
  name_prefix = "${var.gateway_name}-ec2-api-"
  description = "HTTPS from the Cross AZ cluster to the EC2 API"
  vpc_id      = var.vpc_id

  ingress {
    description     = "EC2 API requests from the cluster members"
    protocol        = "tcp"
    from_port       = 443
    to_port         = 443
    security_groups = [local.gateway_security_group_id]
  }

  tags = {
    Name       = "${var.gateway_name}-ec2-api"
    aws-apn-id = "pc:${module.amis.product_code}"
  }
}

resource "aws_vpc_endpoint" "ec2" {
  count               = local.create_ec2_vpc_endpoint ? 1 : 0
  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${data.aws_region.current[0].name}.ec2"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = slice(var.public_subnet_ids, 0, 2)
  security_group_ids  = [aws_security_group.ec2_endpoint[0].id]

  tags = {
    Name       = "${var.gateway_name}-ec2-api"
    aws-apn-id = "pc:${module.amis.product_code}"
  }
}
