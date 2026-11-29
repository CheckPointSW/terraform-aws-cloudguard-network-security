mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }
}
mock_provider "http" {}

override_module {
  target = module.amis
  outputs = {
    ami_id                      = "ami-0123456789abcdef0"
    version_license_with_suffix = "R81.20-BYOL"
    product_code                = "abc"
  }
}

variables {
  vpc_id                 = "vpc-0123456789abcdef0"
  subnet_ids             = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  key_name               = "test-key"
  gateway_SICKey         = "abcdefgh12"
  management_server      = "mgmt"
  configuration_template = "tmpl"
  create_asg_per_az      = true
  gateway_instance_type  = null
}

run "legacy_single_type" {
  command = plan
  variables {
    az_instance_types = {
      a = { subnet_id = "subnet-0123456789abcdef0", instance_type = "c6in.xlarge" }
    }
  }
  assert {
    condition     = jsonencode([for o in aws_autoscaling_group.az["a"].mixed_instances_policy[0].launch_template[0].override : [o.instance_type, o.weighted_capacity]]) == jsonencode([["c6in.xlarge", null]])
    error_message = "override: ${jsonencode(aws_autoscaling_group.az["a"].mixed_instances_policy[0].launch_template[0].override)}"
  }
  assert {
    condition     = aws_autoscaling_policy.az_scale_out["a"].scaling_adjustment == 1 && aws_autoscaling_policy.az_scale_in["a"].scaling_adjustment == -1
    error_message = "scaling step must stay 1"
  }
  assert {
    condition     = aws_autoscaling_group.az["a"].instance_refresh[0].preferences[0].min_healthy_percentage == 100 && aws_autoscaling_group.az["a"].instance_refresh[0].preferences[0].max_healthy_percentage == 110 && aws_autoscaling_group.az["a"].instance_refresh[0].preferences[0].skip_matching
    error_message = "refresh must launch before terminating (100/110) and keep matching gateways"
  }
}

run "legacy_single_instance_group" {
  command = plan
  variables {
    minimum_group_size = 1
    az_instance_types = {
      a = { subnet_id = "subnet-0123456789abcdef0", instance_type = "c6in.xlarge" }
    }
  }
  assert {
    condition     = aws_autoscaling_group.az["a"].instance_refresh[0].preferences[0].min_healthy_percentage == 100 && aws_autoscaling_group.az["a"].instance_refresh[0].preferences[0].max_healthy_percentage == 110 && aws_autoscaling_group.az["a"].instance_refresh[0].preferences[0].skip_matching
    error_message = "a one-gateway group also launches before terminating"
  }
}
