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
run "weighted_lists" {
  command = plan
  variables {
    minimum_group_size = 4
    maximum_group_size = 20
    az_instance_types = {
      a = { subnet_id = "subnet-0123456789abcdef0", instance_types = [{ instance_type = "c6in.2xlarge", weighted_capacity = 4 }, { instance_type = "c5n.2xlarge", weighted_capacity = 4 }, { instance_type = "c6in.xlarge", weighted_capacity = 2 }] }
      b = { subnet_id = "subnet-0123456789abcdef1", instance_types = [{ instance_type = "c6in.xlarge", weighted_capacity = 2 }, { instance_type = "c5n.xlarge", weighted_capacity = 2 }] }
    }
  }
  assert {
    condition     = jsonencode([for o in aws_autoscaling_group.az["a"].mixed_instances_policy[0].launch_template[0].override : [o.instance_type, o.weighted_capacity]]) == jsonencode([["c6in.2xlarge", "4"], ["c5n.2xlarge", "4"], ["c6in.xlarge", "2"]])
    error_message = "a: ${jsonencode(aws_autoscaling_group.az["a"].mixed_instances_policy[0].launch_template[0].override)}"
  }
  assert {
    condition     = aws_autoscaling_policy.az_scale_out["a"].scaling_adjustment == 4 && aws_autoscaling_policy.az_scale_in["a"].scaling_adjustment == -4 && aws_autoscaling_policy.az_scale_out["b"].scaling_adjustment == 2 && aws_autoscaling_policy.az_scale_in["b"].scaling_adjustment == -2
    error_message = "steps must equal the first type's weight"
  }
  assert {
    condition     = aws_autoscaling_group.az["a"].instance_refresh[0].preferences[0].min_healthy_percentage == 100 && aws_autoscaling_group.az["a"].instance_refresh[0].preferences[0].max_healthy_percentage == 110 && aws_autoscaling_group.az["a"].instance_refresh[0].preferences[0].skip_matching && aws_autoscaling_group.az["b"].instance_refresh[0].preferences[0].min_healthy_percentage == 100 && aws_autoscaling_group.az["b"].instance_refresh[0].preferences[0].max_healthy_percentage == 110 && aws_autoscaling_group.az["b"].instance_refresh[0].preferences[0].skip_matching
    error_message = "refresh must launch before terminating (100/110) in every AZ"
  }
  assert {
    condition     = aws_autoscaling_group.az["a"].min_size == 4 && aws_autoscaling_group.az["a"].max_size == 20
    error_message = "sizes pass through as capacity units"
  }
  assert {
    condition     = length(module.validate_az_instance_type) == 4
    error_message = "one validator per distinct type"
  }
}
run "unweighted_list_and_single" {
  command = plan
  variables {
    minimum_group_size = 1
    az_instance_types = {
      a = { subnet_id = "subnet-0123456789abcdef0", instance_types = [{ instance_type = "c6in.xlarge" }, { instance_type = "c5n.xlarge" }] }
      b = { subnet_id = "subnet-0123456789abcdef1", instance_type = "c6in.xlarge" }
    }
  }
  assert {
    condition     = jsonencode([for o in aws_autoscaling_group.az["a"].mixed_instances_policy[0].launch_template[0].override : [o.instance_type, o.weighted_capacity]]) == jsonencode([["c6in.xlarge", null], ["c5n.xlarge", null]])
    error_message = "a: ${jsonencode(aws_autoscaling_group.az["a"].mixed_instances_policy[0].launch_template[0].override)}"
  }
  assert {
    condition     = jsonencode([for o in aws_autoscaling_group.az["b"].mixed_instances_policy[0].launch_template[0].override : [o.instance_type, o.weighted_capacity]]) == jsonencode([["c6in.xlarge", null]])
    error_message = "b: ${jsonencode(aws_autoscaling_group.az["b"].mixed_instances_policy[0].launch_template[0].override)}"
  }
  assert {
    condition     = aws_autoscaling_policy.az_scale_out["a"].scaling_adjustment == 1 && aws_autoscaling_policy.az_scale_in["b"].scaling_adjustment == -1 && aws_autoscaling_group.az["a"].instance_refresh[0].preferences[0].min_healthy_percentage == 100 && aws_autoscaling_group.az["a"].instance_refresh[0].preferences[0].max_healthy_percentage == 110 && aws_autoscaling_group.az["a"].instance_refresh[0].preferences[0].skip_matching
    error_message = "unweighted: one-instance steps, launch-before-terminate refresh"
  }
}
run "reject_1_both" {
  command = plan
  variables {
    az_instance_types = { a = { subnet_id = "subnet-0123456789abcdef0", instance_type = "c6in.xlarge", instance_types = [{ instance_type = "c5n.xlarge" }] } }
  }
  expect_failures = [var.az_instance_types]
}
run "reject_2_neither" {
  command = plan
  variables {
    az_instance_types = { a = { subnet_id = "subnet-0123456789abcdef0" } }
  }
  expect_failures = [var.az_instance_types]
}
run "reject_3_empty_list" {
  command = plan
  variables {
    az_instance_types = { a = { subnet_id = "subnet-0123456789abcdef0", instance_types = [] } }
  }
  expect_failures = [var.az_instance_types]
}
run "reject_4_duplicate" {
  command = plan
  variables {
    az_instance_types = { a = { subnet_id = "subnet-0123456789abcdef0", instance_types = [{ instance_type = "c6in.xlarge" }, { instance_type = "c6in.xlarge" }] } }
  }
  expect_failures = [var.az_instance_types]
}
run "reject_5_blank" {
  command = plan
  variables {
    az_instance_types = { a = { subnet_id = "subnet-0123456789abcdef0", instance_types = [{ instance_type = " " }] } }
  }
  expect_failures = [var.az_instance_types]
}
run "reject_6_over_40" {
  command = plan
  variables {
    az_instance_types = { a = { subnet_id = "subnet-0123456789abcdef0", instance_types = [for i in range(41) : { instance_type = "c6in.${i}xlarge" }] } }
  }
  expect_failures = [var.az_instance_types]
}
run "reject_7_weight_0" {
  command = plan
  variables {
    az_instance_types = { a = { subnet_id = "subnet-0123456789abcdef0", instance_types = [{ instance_type = "c6in.xlarge", weighted_capacity = 0 }] } }
  }
  expect_failures = [var.az_instance_types]
}
run "reject_8_weight_1000" {
  command = plan
  variables {
    az_instance_types = { a = { subnet_id = "subnet-0123456789abcdef0", instance_types = [{ instance_type = "c6in.xlarge", weighted_capacity = 1000 }] } }
  }
  expect_failures = [var.az_instance_types]
}
run "reject_9_weight_frac" {
  command = plan
  variables {
    az_instance_types = { a = { subnet_id = "subnet-0123456789abcdef0", instance_types = [{ instance_type = "c6in.xlarge", weighted_capacity = 1.5 }] } }
  }
  expect_failures = [var.az_instance_types]
}
run "reject_10_mixed_in_group" {
  command = plan
  variables {
    az_instance_types = { a = { subnet_id = "subnet-0123456789abcdef0", instance_types = [{ instance_type = "c6in.xlarge", weighted_capacity = 2 }, { instance_type = "c5n.xlarge" }] } }
  }
  expect_failures = [var.az_instance_types]
}
run "reject_11_mixed_across" {
  command = plan
  variables {
    az_instance_types = { a = { subnet_id = "subnet-0123456789abcdef0", instance_types = [{ instance_type = "c6in.xlarge", weighted_capacity = 2 }] }, b = { subnet_id = "subnet-0123456789abcdef1", instance_type = "c5n.xlarge" } }
  }
  expect_failures = [var.az_instance_types]
}
run "refresh_disabled" {
  command = plan
  variables {
    enable_instance_refresh = false
    az_instance_types       = { a = { subnet_id = "subnet-0123456789abcdef0", instance_type = "c6in.xlarge" } }
  }
  assert {
    condition     = length(aws_autoscaling_group.az["a"].instance_refresh) == 0
    error_message = "enable_instance_refresh = false must drop the refresh block"
  }
}
run "reject_12_whitespace" {
  command = plan
  variables {
    az_instance_types = { a = { subnet_id = "subnet-0123456789abcdef0", instance_types = [{ instance_type = "c6in.xlarge " }] } }
  }
  expect_failures = [var.az_instance_types]
}
run "reject_13_max_below_weight" {
  command = plan
  variables {
    minimum_group_size = 2
    maximum_group_size = 3
    az_instance_types  = { a = { subnet_id = "subnet-0123456789abcdef0", instance_types = [{ instance_type = "c6in.2xlarge", weighted_capacity = 4 }] } }
  }
  expect_failures = [aws_autoscaling_group.az]
}
