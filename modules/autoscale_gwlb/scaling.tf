variable "create_asg_per_az" {
  type        = bool
  description = "False (default) creates one ASG across selected AZs and requires an empty az_instance_types map. True requires gateway_instance_type to be omitted or null and a nonempty instance type in each map entry. It creates one ASG per map entry and, unless an existing IAM instance profile is supplied, a shared gateway IAM role/profile; an empty map creates no ASGs but retains the selected IAM behavior. When used through gwlb_master, public-subnet routing is unchanged: one route table and association per configured subnet, with default routes when enabled, in either ASG mode. The launch template is always created."
  default     = false
}

variable "enable_instance_refresh" {
  type        = bool
  description = "Applies to per-AZ ASGs (create_asg_per_az=true) and to one ASG given a gateway_instance_type list; one ASG with a single instance type is never refreshed. True (default) replaces gateways automatically after a launch template or instance type change: new gateways launch and pass health checks before old ones terminate, a few at a time (up to 110% of desired capacity), and gateways whose launch template version and instance type are still current are kept. False leaves running gateways in place, and only new launches use the change."
  default     = true
  nullable    = false
}

variable "az_instance_types" {
  type = map(object({
    subnet_id     = string
    instance_type = optional(string)
    instance_types = optional(list(object({
      instance_type     = string
      weighted_capacity = optional(number)
    })))
  }))
  description = "Gateway groups keyed by AZ with subnet_id and either instance_type (one type) or instance_types (up to 40 {instance_type, weighted_capacity} entries in priority order; the ASG launches the first type with available capacity and falls back down the list). weighted_capacity is all-or-none across every group: when set, each is a whole number from 1 to 999, minimum_group_size and maximum_group_size count capacity units instead of instances, and each scaling step adds or removes the first type's weight. Each group starts at minimum_group_size and scales up to maximum_group_size. Only valid with create_asg_per_az=true; gateway_instance_type must be omitted or null."
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for v in values(var.az_instance_types) : try(length(trimspace(v.instance_type)) > 0, false) != try(length(v.instance_types) > 0, false)])
    error_message = "Each az_instance_types entry must set exactly one of a nonempty instance_type or a nonempty instance_types list; there is no gateway_instance_type fallback."
  }

  validation {
    condition = alltrue([for v in values(var.az_instance_types) : v.instance_types == null ? true : (
      length(v.instance_types) <= 40
      && alltrue([for t in v.instance_types : try(length(trimspace(t.instance_type)) > 0, false)])
      && length(distinct([for t in v.instance_types : t.instance_type])) == length(v.instance_types)
    )])
    error_message = "Each instance_types list holds at most 40 entries, each with a nonempty instance_type and no duplicates."
  }

  validation {
    condition = alltrue(flatten([for v in values(var.az_instance_types) : [
      for name in concat(v.instance_type == null ? [] : [v.instance_type], v.instance_types == null ? [] : v.instance_types[*].instance_type) : try(name == trimspace(name), true)
    ]]))
    error_message = "Instance type names must not have leading or trailing spaces, such as \"c5.large \"."
  }

  validation {
    condition = alltrue([for t in flatten([for v in values(var.az_instance_types) : v.instance_types == null ? [] : v.instance_types]) :
      t.weighted_capacity == null ? true : (t.weighted_capacity >= 1 && t.weighted_capacity <= 999 && floor(t.weighted_capacity) == t.weighted_capacity)
    ])
    error_message = "Each weighted_capacity must be a whole number from 1 to 999."
  }

  // AWS requires a weight on every override once one has a weight, and minimum_group_size and
  // maximum_group_size are shared by every group, so all groups must count the same unit.
  validation {
    condition = length(distinct(flatten([for v in values(var.az_instance_types) :
      v.instance_types == null ? [false] : [for t in v.instance_types : t.weighted_capacity != null]
    ]))) <= 1
    error_message = "Set weighted_capacity on every instance_types entry in every group, or on none. With weights, minimum_group_size and maximum_group_size count capacity units, so groups cannot mix weighted and unweighted types."
  }

  validation {
    condition     = alltrue([for k, v in var.az_instance_types : can(regex("^subnet-[0-9a-f]{8,17}$", v.subnet_id))])
    error_message = "Each az_instance_types entry must name a subnet id (subnet-<hex>)."
  }
}

resource "aws_autoscaling_policy" "az_scale_in" {
  for_each               = local.per_az_groups
  name                   = "${aws_autoscaling_group.az[each.key].name}-scale-in"
  autoscaling_group_name = aws_autoscaling_group.az[each.key].name
  adjustment_type        = "ChangeInCapacity"
  policy_type            = "SimpleScaling"
  scaling_adjustment     = -local.per_az_primary_weight[each.key]
  cooldown               = 300
}

resource "aws_cloudwatch_metric_alarm" "az_scale_in" {
  for_each            = local.per_az_groups
  alarm_name          = "${aws_autoscaling_group.az[each.key].name}-scale-in"
  alarm_description   = "Scale-down if CPU < ${var.scale_in_cpu_threshold}% for 10 minutes"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 2
  tags                = var.custom_tags
  treat_missing_data  = "missing"
  threshold           = var.scale_in_cpu_threshold
  comparison_operator = "LessThanThreshold"
  dimensions          = { AutoScalingGroupName = aws_autoscaling_group.az[each.key].name }
  alarm_actions       = [aws_autoscaling_policy.az_scale_in[each.key].arn]

  lifecycle {
    precondition {
      condition     = var.scale_in_cpu_threshold < var.scale_out_cpu_threshold
      error_message = "scale_in_cpu_threshold (${var.scale_in_cpu_threshold}) must be lower than scale_out_cpu_threshold (${var.scale_out_cpu_threshold}). Keep it at least 20 points lower to avoid flapping."
    }
  }
}

resource "aws_autoscaling_policy" "az_scale_out" {
  for_each               = local.per_az_groups
  name                   = "${aws_autoscaling_group.az[each.key].name}-scale-out"
  autoscaling_group_name = aws_autoscaling_group.az[each.key].name
  adjustment_type        = "ChangeInCapacity"
  policy_type            = "SimpleScaling"
  scaling_adjustment     = local.per_az_primary_weight[each.key]
  cooldown               = var.scale_out_cooldown
}

resource "aws_cloudwatch_metric_alarm" "az_scale_out" {
  for_each            = local.per_az_groups
  alarm_name          = "${aws_autoscaling_group.az[each.key].name}-scale-out"
  alarm_description   = "Scale-up if CPU > ${var.scale_out_cpu_threshold}% for 10 minutes"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 2
  tags                = var.custom_tags
  treat_missing_data  = "missing"
  threshold           = var.scale_out_cpu_threshold
  comparison_operator = "GreaterThanThreshold"
  dimensions          = { AutoScalingGroupName = aws_autoscaling_group.az[each.key].name }
  alarm_actions       = [aws_autoscaling_policy.az_scale_out[each.key].arn]
}

module "validate_az_instance_type" {
  source   = "../instance_type"
  for_each = toset(concat(flatten([for overrides in values(local.per_az_overrides) : overrides[*].instance_type]), local.gateway_overrides[*].instance_type))

  chkp_type     = "gateway"
  instance_type = each.value
}
