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
  create_asg_per_az      = false
}
run "single_type_unchanged" {
  command = plan
  variables {
    gateway_instance_type = "c5.xlarge"
  }
  assert {
    condition     = aws_launch_template.asg_launch_template.instance_type == "c5.xlarge" && length(aws_autoscaling_group.asg[0].launch_template) == 1 && length(aws_autoscaling_group.asg[0].mixed_instances_policy) == 0 && length(aws_autoscaling_group.asg[0].instance_refresh) == 0
    error_message = "one type keeps the plain launch template and no refresh"
  }
  assert {
    condition     = aws_autoscaling_policy.scale_up_policy[0].scaling_adjustment == 1 && aws_autoscaling_policy.scale_down_policy[0].scaling_adjustment == -1 && length(module.validate_az_instance_type) == 0
    error_message = "one type keeps one-instance steps"
  }
}
run "default_type" {
  command = plan
  assert {
    condition     = aws_launch_template.asg_launch_template.instance_type == "c6in.xlarge" && length(aws_autoscaling_group.asg[0].instance_refresh) == 0
    error_message = "null keeps c6in.xlarge"
  }
}
run "list_unweighted" {
  command = plan
  variables {
    gateway_instance_type = ["c6in.xlarge", "c5n.xlarge"]
  }
  assert {
    condition     = aws_launch_template.asg_launch_template.instance_type == null && length(aws_autoscaling_group.asg[0].launch_template) == 0
    error_message = "a list moves the type into overrides"
  }
  assert {
    condition     = jsonencode([for o in aws_autoscaling_group.asg[0].mixed_instances_policy[0].launch_template[0].override : [o.instance_type, o.weighted_capacity]]) == jsonencode([["c6in.xlarge", null], ["c5n.xlarge", null]])
    error_message = "overrides: ${jsonencode([for o in aws_autoscaling_group.asg[0].mixed_instances_policy[0].launch_template[0].override : [o.instance_type, o.weighted_capacity]])}"
  }
  assert {
    condition     = aws_autoscaling_group.asg[0].instance_refresh[0].preferences[0].min_healthy_percentage == 100 && aws_autoscaling_group.asg[0].instance_refresh[0].preferences[0].max_healthy_percentage == 110 && aws_autoscaling_group.asg[0].instance_refresh[0].preferences[0].skip_matching
    error_message = "list mode refreshes like per-AZ groups"
  }
  assert {
    condition     = aws_autoscaling_policy.scale_up_policy[0].scaling_adjustment == 1 && aws_autoscaling_policy.scale_down_policy[0].scaling_adjustment == -1 && length(module.validate_az_instance_type) == 2
    error_message = "unweighted list: one-instance steps, one validator per type"
  }
}
run "list_weighted" {
  command = plan
  variables {
    minimum_group_size    = 4
    maximum_group_size    = 20
    gateway_instance_type = [{ instance_type = "c6in.2xlarge", weighted_capacity = 4 }, { instance_type = "c6in.xlarge", weighted_capacity = 2 }]
  }
  assert {
    condition     = jsonencode([for o in aws_autoscaling_group.asg[0].mixed_instances_policy[0].launch_template[0].override : [o.instance_type, o.weighted_capacity]]) == jsonencode([["c6in.2xlarge", "4"], ["c6in.xlarge", "2"]])
    error_message = "overrides: ${jsonencode([for o in aws_autoscaling_group.asg[0].mixed_instances_policy[0].launch_template[0].override : [o.instance_type, o.weighted_capacity]])}"
  }
  assert {
    condition     = aws_autoscaling_policy.scale_up_policy[0].scaling_adjustment == 4 && aws_autoscaling_policy.scale_down_policy[0].scaling_adjustment == -4
    error_message = "steps must equal the first type's weight"
  }
}
run "list_refresh_disabled" {
  command = plan
  variables {
    enable_instance_refresh = false
    gateway_instance_type   = ["c6in.xlarge"]
  }
  assert {
    condition     = length(aws_autoscaling_group.asg[0].instance_refresh) == 0
    error_message = "enable_instance_refresh = false must drop the refresh block"
  }
}
run "reject_whitespace_string" {
  command = plan
  variables {
    gateway_instance_type = "c5.xlarge "
  }
  expect_failures = [var.gateway_instance_type]
}
run "reject_whitespace_list" {
  command = plan
  variables {
    gateway_instance_type = ["c6in.xlarge", " c5n.xlarge"]
  }
  expect_failures = [var.gateway_instance_type]
}
run "reject_unknown_key" {
  command = plan
  variables {
    gateway_instance_type = [{ instance_type = "c6in.xlarge", weight = 2 }]
  }
  expect_failures = [var.gateway_instance_type]
}
run "reject_mixed_weights" {
  command = plan
  variables {
    gateway_instance_type = [{ instance_type = "c6in.2xlarge", weighted_capacity = 4 }, { instance_type = "c6in.xlarge" }]
  }
  expect_failures = [var.gateway_instance_type]
}
run "reject_duplicate" {
  command = plan
  variables {
    gateway_instance_type = ["c6in.xlarge", "c6in.xlarge"]
  }
  expect_failures = [var.gateway_instance_type]
}
run "reject_empty_list" {
  command = plan
  variables {
    gateway_instance_type = []
  }
  expect_failures = [var.gateway_instance_type]
}
run "reject_max_below_weight" {
  command = plan
  variables {
    minimum_group_size    = 1
    maximum_group_size    = 3
    gateway_instance_type = [{ instance_type = "c6in.2xlarge", weighted_capacity = 4 }]
  }
  expect_failures = [aws_autoscaling_group.asg]
}
