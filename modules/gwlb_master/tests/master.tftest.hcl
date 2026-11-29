mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }
  mock_data "aws_region" {
    defaults = { name = "us-east-1" }
  }
}
mock_provider "http" {
  mock_data "http" {
    defaults = {
      response_body = <<-EOT
        Mappings:
          RegionMap:
            us-east-1:
              R82BYOLGW: ami-0123456789abcdef0
              R82BYOLMGMT: ami-0123456789abcdef1
          ConverterMap:
            R82-BYOL-GW:
              Value: R82BYOLGW
              License: BYOL
            R82-BYOL-MGMT-BLINK:
              Value: R82BYOLMGMT
              License: BYOL
            R82-BYOL-MGMT:
              Value: R82BYOLMGMT
              License: BYOL
            R82-BYOL:
              Value: R82BYOLGW
              License: BYOL
            R81.20-BYOL-GW:
              Value: R82BYOLGW
              License: BYOL
            R81.20-BYOL-MGMT-BLINK:
              Value: R82BYOLMGMT
              License: BYOL
            R81.20-BYOL-MGMT:
              Value: R82BYOLMGMT
              License: BYOL
      EOT
    }
  }
}
override_module {
  target  = module.amis
  outputs = { ami_id = "ami-0123456789abcdef0", version_license_with_suffix = "R81.20-BYOL", product_code = "abc" }
}
override_module {
  target  = module.gwlb.module.amis
  outputs = { ami_id = "ami-0123456789abcdef0", version_license_with_suffix = "R81.20-BYOL", product_code = "abc" }
}
override_module {
  target  = module.gwlb.module.autoscale_gwlb.module.amis
  outputs = { ami_id = "ami-0123456789abcdef0", version_license_with_suffix = "R81.20-BYOL", product_code = "abc" }
}
override_module {
  target  = module.gwlb.module.management.module.amis
  outputs = { ami_id = "ami-0123456789abcdef0", version_license_with_suffix = "R81.20-BYOL", product_code = "abc" }
}


variables {
  public_subnets_map     = { "us-east-1a" = 1, "us-east-1b" = 2 }
  subnets_bit_length     = 8
  admin_cidr             = "10.0.0.0/8"
  gateways_addresses     = "10.0.0.0/8"
  key_name               = "test-key"
  gateway_SICKey         = "abcdefgh12"
  management_server      = "mgmt"
  configuration_template = "tmpl"
  create_asg_per_az      = true
  gateway_instance_type  = null
}
run "string_list_and_objects" {
  command = plan
  variables {
    az_instance_types = { "us-east-1a" = "c6in.xlarge", "us-east-1b" = ["c6in.2xlarge", { instance_type = "c5n.2xlarge" }] }
  }
  assert {
    condition     = jsonencode(local.az_instance_types) == jsonencode({ "us-east-1a" = [{ instance_type = "c6in.xlarge", weighted_capacity = null }], "us-east-1b" = [{ instance_type = "c6in.2xlarge", weighted_capacity = null }, { instance_type = "c5n.2xlarge", weighted_capacity = null }] })
    error_message = "normalized: ${jsonencode(local.az_instance_types)}"
  }
}
run "legacy_map_of_strings" {
  command = plan
  variables {
    az_instance_types = { "us-east-1a" = "c6in.xlarge", "us-east-1b" = "c5n.xlarge" }
  }
  assert {
    condition     = jsonencode(local.az_instance_types["us-east-1b"]) == jsonencode([{ instance_type = "c5n.xlarge", weighted_capacity = null }])
    error_message = "normalized: ${jsonencode(local.az_instance_types)}"
  }
}
run "weighted" {
  command = plan
  variables {
    minimum_group_size = 4
    az_instance_types  = { "us-east-1a" = [{ instance_type = "c6in.2xlarge", weighted_capacity = 4 }, { instance_type = "c6in.xlarge", weighted_capacity = 2 }] }
  }
  assert {
    condition     = jsonencode(local.az_instance_types) == jsonencode({ "us-east-1a" = [{ instance_type = "c6in.2xlarge", weighted_capacity = 4 }, { instance_type = "c6in.xlarge", weighted_capacity = 2 }] })
    error_message = "normalized: ${jsonencode(local.az_instance_types)}"
  }
}
run "reject_empty_list" {
  command = plan
  variables {
    az_instance_types = { "us-east-1a" = [] }
  }
  expect_failures = [var.az_instance_types]
}
run "reject_object_without_type" {
  command = plan
  variables {
    az_instance_types = { "us-east-1a" = [{ weighted_capacity = 2 }] }
  }
  expect_failures = [var.az_instance_types]
}
run "reject_unknown_key" {
  command = plan
  variables {
    az_instance_types = { "us-east-1a" = [{ instance_type = "c6in.xlarge", weight = 2 }] }
  }
  expect_failures = [var.az_instance_types]
}
run "reject_whitespace" {
  command = plan
  variables {
    az_instance_types = { "us-east-1a" = "c6in.xlarge " }
  }
  expect_failures = [var.az_instance_types]
}
run "single_asg_string" {
  command = plan
  variables {
    create_asg_per_az     = false
    az_instance_types     = {}
    gateway_instance_type = "c6in.xlarge"
  }
  assert {
    condition     = length(module.validate_instance_type) == 1
    error_message = "one type is still checked against the allowed list"
  }
}
run "single_asg_list" {
  command = plan
  variables {
    create_asg_per_az     = false
    az_instance_types     = {}
    gateway_instance_type = ["c6in.xlarge", { instance_type = "c5n.xlarge" }]
  }
  assert {
    condition     = length(module.validate_instance_type) == 0
    error_message = "list entries are checked in autoscale_gwlb instead"
  }
}
run "reject_gateway_unknown_key" {
  command = plan
  variables {
    create_asg_per_az     = false
    az_instance_types     = {}
    gateway_instance_type = [{ instance_type = "c6in.xlarge", weight = 2 }]
  }
  expect_failures = [var.gateway_instance_type]
}
