# Check Point CloudGuard Network Auto Scaling GWLB Terraform module for AWS

Terraform module which deploys an Auto Scaling Group of Check Point Security Gateways into an existing VPC.

These types of Terraform resources are supported:
* [Launch template](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/launch_template)
* [Auto Scaling Group](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/autoscaling_group)
* [Security group](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group)
* [CloudWatch Metric Alarm](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm)


See the [GWLB Auto Scaling Group guide](https://sc1.checkpoint.com/documents/IaaS/WebAdminGuides/EN/CP_CloudGuard_Network_for_AWS_Gateway_Load_Balancer_ASG/Content/Topics-AWS-GWLB-ASG-DG/Introduction.htm) for additional information

This solution uses the following modules:
- amis


## Usage
Follow best practices for using CGNS modules on [the root page](https://registry.terraform.io/modules/checkpointsw/cloudguard-network-security/aws/latest#:~:text=Best%20Practices%20for%20Using%20Our%20Modules).


**Example:**
```hcl
provider "aws" {}

module "example_module" {

    source  = "CheckPointSW/cloudguard-network-security/aws//modules/autoscale_gwlb"
    version = "1.2.1"

        // --- Environment ---
    prefix = "env1"
    asg_name = "autoscaling_group"

    // --- VPC Network Configuration ---
    vpc_id = "vpc-12345678"
    subnet_ids = ["subnet-abc123", "subnet-def456"]

    // --- Automatic Provisioning with Security Management Server Settings ---
    gateways_provision_address_type = "private"
    management_server = "mgmt_env1"
    configuration_template = "tmpl_env1"

    // --- EC2 Instances Configuration ---
    gateway_name = "asg_gateway"
    gateway_instance_type = "c5.xlarge"
    key_name = "publickey"
    ip_mode = "IPv4"
    allocate_public_IP = false
    instances_tags = {
        key1 = "value1"
        key2 = "value2"
    }

    // --- Auto Scaling Configuration ---
    minimum_group_size = 2
    maximum_group_size = 10
    scale_out_cpu_threshold = 80
    scale_in_cpu_threshold = 60
    scale_out_cooldown = 300
    target_groups = ["arn:aws:tg1/abc123", "arn:aws:tg2/def456"]

    // --- Check Point Settings ---
    gateway_version = "R81.20-BYOL"
    admin_shell = "/etc/cli.sh"
    gateway_password_hash = ""
    gateway_maintenance_mode_password_hash = "" # For R81.10 and below the gateway_password_hash is used also as maintenance-mode password.
    gateway_SICKey = "12345678"
    enable_instance_connect = false
    allow_upload_download = true
    enable_cloudwatch = false
    gateway_bootstrap_script = "echo 'this is bootstrap script' > /home/admin/bootstrap.txt"
    existing_security_group_id = ""
}
```

## Inputs

| Name                                   | Description                                                                                                                                                                     | Type         | Allowed Values                                                                                                 |
|----------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|--------------|---------------------------------------------------------------------------------------------------------------|
| prefix                                 | (Optional) Instances name prefix                                                                                                                                                | string       |                                                                                                               |
| asg_name | Optional name prefix for the single ASG across selected AZs; explicit value wins. | string | `null`; default prefix `Check-Point-ASG-tf` |
| vpc_id                                 | The VPC ID in which to deploy                                                                                                                                                  | string       |                                                                                                               |
| subnet_ids                             | List of public subnet IDs to launch resources into. Recommended at least 2                                                                                                     | list(string) |                                                                                                               |
| gateways_provision_address_type        | Determines if the gateways are provisioned using their private or public address.                                                                                              | string       | - private<br>- public<br>**Default:** private                                                                 |
| management_server                      | The name that represents the Security Management Server in the CME configuration                                                                                               | string       |                                                                                                               |
| configuration_template                 | Name of the provisioning template in the CME configuration                                                                                                                     | string       |                                                                                                               |
| gateway_name | Optional gateway/launch-template name; see naming rules below. | string | `null`; default label `Check-Point-ASG-gateway-tf` |
| gateway_instance_type                  | Instance type for one ASG across selected AZs: one type, or a priority-ordered list of up to 40 type strings or `{instance_type, weighted_capacity}` objects (see notes). Omit in per-AZ mode. | string or list       | - c5.large<br/>- c5.xlarge<br/>- c5.2xlarge<br/>- c5.4xlarge<br/>- c5.9xlarge<br/>- c5.12xlarge<br/>- c5.18xlarge<br/>- c5.24xlarge<br/>- c5n.large<br/>- c5n.xlarge<br/>- c5n.2xlarge<br/>- c5n.4xlarge<br/>- c5n.9xlarge<br/>- c5n.18xlarge<br/>- c5d.large<br/>- c5d.xlarge<br/>- c5d.2xlarge<br/>- c5d.4xlarge<br/>- c5d.9xlarge<br/>- c5d.12xlarge<br/>- c5d.18xlarge<br/>- c5d.24xlarge<br/>- m5.large<br/>- m5.xlarge<br/>- m5.2xlarge<br/>- m5.4xlarge<br/>- m5.8xlarge<br/>- m5.12xlarge<br/>- m5.16xlarge<br/>- m5.24xlarge<br/>- m6i.large<br/>- m6i.xlarge<br/>- m6i.2xlarge<br/>- m6i.4xlarge<br/>- m6i.8xlarge<br/>- m6i.12xlarge<br/>- m6i.16xlarge<br/>- m6i.24xlarge<br/>- m6i.32xlarge<br/>- c6i.large<br/>- c6i.xlarge<br/>- c6i.2xlarge<br/>- c6i.4xlarge<br/>- c6i.8xlarge<br/>- c6i.12xlarge<br/>- c6i.16xlarge<br/>- c6i.24xlarge<br/>- c6i.32xlarge<br/>- c6in.large<br/>- c6in.xlarge<br/>- c6in.2xlarge<br/>- c6in.4xlarge<br/>- c6in.8xlarge<br/>- c6in.12xlarge<br/>- c6in.16xlarge<br/>- c6in.24xlarge<br/>- c6in.32xlarge<br/>- r5.large<br/>- r5.xlarge<br/>- r5.2xlarge<br/>- r5.4xlarge<br/>- r5.8xlarge<br/>- r5.12xlarge<br/>- r5.16xlarge<br/>- r5.24xlarge<br/>- r5a.large<br/>- r5a.xlarge<br/>- r5a.2xlarge<br/>- r5a.4xlarge<br/>- r5a.8xlarge<br/>- r5a.12xlarge<br/>- r5a.16xlarge<br/>- r5a.24xlarge<br/>- r5b.large<br/>- r5b.xlarge<br/>- r5b.2xlarge<br/>- r5b.4xlarge<br/>- r5b.8xlarge<br/>- r5b.12xlarge<br/>- r5b.16xlarge<br/>- r5b.24xlarge<br/>- r5n.large<br/>- r5n.xlarge<br/>- r5n.2xlarge<br/>- r5n.4xlarge<br/>- r5n.8xlarge<br/>- r5n.12xlarge<br/>- r5n.16xlarge<br/>- r5n.24xlarge<br/>- r6i.large<br/>- r6i.xlarge<br/>- r6i.2xlarge<br/>- r6i.4xlarge<br/>- r6i.8xlarge<br/>- r6i.12xlarge<br/>- r6i.16xlarge<br/>- r6i.24xlarge<br/>- r6i.32xlarge<br/>- m6a.large<br/>- m6a.xlarge<br/>- m6a.2xlarge<br/>- m6a.4xlarge<br/>- m6a.8xlarge<br/>- m6a.12xlarge<br/>- m6a.16xlarge<br/>- m6a.24xlarge<br/>- m6a.32xlarge<br/>- m6a.48xlarge<br/>- r7a.xlarge<br/>- r7a.2xlarge<br/>- r7a.4xlarge<br/>- r7a.8xlarge<br/>- r7a.12xlarge<br/>- r7a.16xlarge<br/>- r7a.24xlarge<br/>- r7a.32xlarge<br/>- r7a.48xlarge<br/>- c7a.large<br/>- c7a.xlarge<br/>- c7a.2xlarge<br/>- c7a.4xlarge<br/>- c7a.8xlarge<br/>- c7a.12xlarge<br/>- c7a.16xlarge<br/>- c7a.24xlarge<br/>- c7a.32xlarge<br/>- c7a.48xlarge<br/>- c7a.metal-48xl<br/>- c8a.large<br/>- c8a.xlarge<br/>- c8a.2xlarge<br/>- c8a.4xlarge<br/>- c8a.8xlarge<br/>- c8a.12xlarge<br/>- c8a.16xlarge<br/>- c8a.24xlarge<br/>- c8a.48xlarge<br/>- c8a.metal-24xl<br/>- c8a.metal-48xl<br/>- c7i.large<br/>- c7i.xlarge<br/>- c7i.2xlarge<br/>- c7i.4xlarge<br/>- c7i.8xlarge<br/>- c7i.12xlarge<br/>- c7i.16xlarge<br/>- c7i.24xlarge<br/>- c7i.32xlarge<br/>- c7i.48xlarge<br/>- c7i.metal-24xl<br/>- c7i.metal-48xl<br/>- c7i-flex.large<br/>- c7i-flex.xlarge<br/>- c7i-flex.2xlarge<br/>- c7i-flex.4xlarge<br/>- c7i-flex.8xlarge<br/>- c7i-flex.12xlarge<br/>- c7i-flex.16xlarge<br/>- m7a.large<br/>- m7a.xlarge<br/>- m7a.2xlarge<br/>- m7a.4xlarge<br/>- m7a.8xlarge<br/>- m7a.12xlarge<br/>- m7a.16xlarge<br/>- m7a.24xlarge<br/>- m7a.32xlarge<br/>- m7a.48xlarge<br/>- m7i.large<br/>- m7i.xlarge<br/>- m7i.2xlarge<br/>- m7i.4xlarge<br/>- m7i.8xlarge<br/>- m7i.12xlarge<br/>- m7i.16xlarge<br/>- m7i.24xlarge<br/>- m7i.48xlarge<br/>- m7i.metal-24xl<br/>- m7i.metal-48xl<br/>- r7i.large<br/>- r7i.xlarge<br/>- r7i.2xlarge<br/>- r7i.4xlarge<br/>- r7i.8xlarge<br/>- r7i.12xlarge<br/>- r7i.16xlarge<br/>- r7i.24xlarge<br/>- r7i.48xlarge<br/>- r7i.metal-24xl<br/>- r7i.metal-48xl<br/>- r7iz.large<br/>- r7iz.xlarge<br/>- r7iz.2xlarge<br/>- r7iz.4xlarge<br/>- r7iz.8xlarge<br/>- r7iz.12xlarge<br/>- r7iz.16xlarge<br/>- r7iz.32xlarge<br/>- r7iz.metal-16xl<br/>- r7iz.metal-32xl<br/>- c8i.large<br/>- c8i.xlarge<br/>- c8i.2xlarge<br/>- c8i.4xlarge<br/>- c8i.8xlarge<br/>- c8i.12xlarge<br/>- c8i.16xlarge<br/>- c8i.24xlarge<br/>- c8i.32xlarge<br/>- c8i.48xlarge<br/>- c8i.96xlarge<br/>- c8i.metal-48xl<br/>- c8i.metal-96xl<br/>- c8in.large<br/>- c8in.xlarge<br/>- c8in.2xlarge<br/>- c8in.4xlarge<br/>- c8in.8xlarge<br/>- c8in.12xlarge<br/>- c8in.16xlarge<br/>- c8in.24xlarge<br/>- c8in.32xlarge<br/>- c8in.48xlarge<br/>- c8in.96xlarge<br/>- c8ine.large<br/>- c8ine.xlarge<br/>- c8ine.2xlarge<br/>- c8ine.4xlarge<br/>- c8ine.8xlarge<br/>- c8ine.12xlarge<br/>- m8ine.large<br/>- m8ine.xlarge<br/>- m8ine.2xlarge<br/>- m8ine.4xlarge<br/>- m8ine.8xlarge<br/>- m8ine.12xlarge<br/>- m8i-flex.large<br/>- m8i-flex.xlarge<br/>- m8i-flex.2xlarge<br/>- m8i-flex.4xlarge<br/>- m8i-flex.8xlarge<br/>- m8i-flex.12xlarge<br/>- m8i-flex.16xlarge<br/>- m8i.large<br/>- m8i.xlarge<br/>- m8i.2xlarge<br/>- m8i.4xlarge<br/>- m8i.8xlarge<br/>- m8i.12xlarge<br/>- m8i.16xlarge<br/>- m8i.24xlarge<br/>- m8i.32xlarge<br/>- m8i.48xlarge<br/>- m8i.96xlarge<br/>- m8i.metal-48xl<br/>- m8i.metal-96xl<br/>- r8i.large<br/>- r8i.xlarge<br/>- r8i.2xlarge<br/>- r8i.4xlarge<br/>- r8i.8xlarge<br/>- r8i.12xlarge<br/>- r8i.16xlarge<br/>- r8i.24xlarge<br/>- r8i.32xlarge<br/>- r8i.48xlarge<br/>- r8i.96xlarge<br/>- r8i.metal-48xl<br/>- r8i.metal-96xl<br/>- m8a.large<br/>- m8a.xlarge<br/>- m8a.2xlarge<br/>- m8a.4xlarge<br/>- m8a.8xlarge<br/>- m8a.12xlarge<br/>- m8a.16xlarge<br/>- m8a.24xlarge<br/>- m8a.48xlarge<br/>- r8a.xlarge<br/>- r8a.2xlarge<br/>- r8a.4xlarge<br/>- r8a.8xlarge<br/>- r8a.12xlarge<br/>- r8a.16xlarge<br/>- r8a.24xlarge<br/>- r8a.48xlarge<br/><br/>**Default:** c6in.xlarge |
| existing_iam_instance_profile_name | Existing gateway EC2 instance-profile name. Nonempty skips IaaS gateway IAM and CloudWatch policy creation; the caller owns its permissions. Empty preserves existing behavior. | string | `""` |
| key_name                               | The EC2 Key Pair name to allow SSH access to the instances                                                                                                                     | string       |                                                                                                               |
| ip_mode                                | Specifies the IP mode for the GWLB. When set to DualStack, the gateway supports both IPv4 and IPv6 traffic. [Please see version compatibility in the following guide](https://sc1.checkpoint.com/documents/IaaS/WebAdminGuides/EN/CP_CloudGuard_Network_for_AWS_Gateway_Load_Balancer_ASG/Content/Topics-AWS-GWLB-ASG-DG/IPv6-Support.htm)                                                                                                                                      | string        | "IPv4"/"DualStack"<br/>**Default:** "IPv4"                                                                             |
| allocate_public_IP                     | Allocate a Public IP for gateway members.                                                                                                                                      | bool         | true/false<br>**Default:** false                                                                              |
| volume_size                            | Root volume size (GB) - minimum 100                                                                                                                                            | number       | **Default:** 100                                                                                              |
| enable_volume_encryption               | Encrypt Environment instances volume with default AWS KMS key                                                                                                                  | bool         | true/false<br>**Default:** true                                                                               |
| instances_tags                         | (Optional) A map of tags as key=value pairs. All tags will be added to all AutoScaling Group instances                                                                          | map(string)  | **Default:** {}                                                                                               |
| metadata_imdsv2_required               | Set true to deploy the instance with metadata v2 token required                                                                                                                | bool         | true/false<br>**Default:** true                                                                               |
| minimum_group_size                     | The minimum number of instances in the Auto Scaling group, or capacity units when `weighted_capacity` is set                                                                                                                      | number       | **Default:** 2                                                                                                |
| maximum_group_size                     | The maximum number of instances in the Auto Scaling group, or capacity units when `weighted_capacity` is set                                                                                                                      | number       | **Default:** 10                                                                                               |
| scale_out_cpu_threshold                | Scale out by one Security Gateway (or the first instance type's `weighted_capacity` when weights are set) when the Auto Scaling group's average CPU utilization (%) stays above this value for 10 minutes. Keep scale_in_cpu_threshold at least 20 points lower to avoid flapping, e.g. 80/60 (default) or 70/45 for sustained large flows | number       | 0 - 100 <br/>**Default:** 80                                                                                  |
| scale_in_cpu_threshold                 | Scale in by one Security Gateway (or the first instance type's `weighted_capacity` when weights are set) when the Auto Scaling group's average CPU utilization (%) stays below this value for 10 minutes. Must be lower than scale_out_cpu_threshold (checked at plan time); keep it at least 20 points lower to avoid flapping, e.g. 80/60 (default) or 70/45 for sustained large flows | number       | 0 - 100 <br/>**Default:** 60                                                                                  |
| scale_out_cooldown                     | Seconds the ASG waits after a scale-out before it scales again. Set it longer than a new Security Gateway takes to handle traffic, so one CPU spike does not add two gateways | number       | 0 or more, in seconds <br/>**Default:** 300                                                                   |
| target_groups                          | (Optional) List of Target Group ARNs to associate with the Auto Scaling group                                                                                                  | list(string) |                                                                                                               |
| gateway_version                        | Gateway version and license                                                                                                                                                    | string       | - R81.20-BYOL<br>- R81.20-PAYG-NGTP<br>- R82-BYOL<br>- R82-PAYG-NGTP<br>- R82-PAYG-NGTX<br>- R82.10-BYOL<br>- R82.10-PAYG-NGTP<br>- R82.10-PAYG-NGTX<br>- R82.20-BYOL<br>- R82.20-PAYG-NGTP<br>- R82.20-PAYG-NGTX<br>**Default:** R81.20-BYOL                                 |
| admin_shell                            | Set the admin shell to enable advanced command line configuration                                                                                                              | string       | - /etc/cli.sh<br>- /bin/bash<br>- /bin/csh<br>**Default:** /etc/cli.sh                                        |
| gateway_password_hash                  | (Optional) Check Point recommends setting Admin user's password and maintenance-mode password for recovery purposes.                                                           | string       |                                                                                                               |
| gateway_SICKey                         | The Secure Internal Communication key for trusted connection between Check Point components (at least 8 alphanumeric characters)                                                | string       | Required; no default                                                                                       |
| enable_instance_connect                | Enable SSH connection over AWS web console. Supporting regions can be found [here](https://aws.amazon.com/about-aws/whats-new/2019/06/introducing-amazon-ec2-instance-connect/) | bool         | true/false<br>**Default:** false                                                                              |
| allow_upload_download                  | Automatically download Blade Contracts and other important data. Improve product experience by sending data to Check Point                                                      | bool         | true/false<br>**Default:** true                                                                               |
| enable_cloudwatch                      | Report Check Point specific CloudWatch metrics                                                                                                                                | bool         | true/false<br>**Default:** false                                                                              |
| gateway_bootstrap_script               | (Optional) Semicolon (;) separated commands to run on the initial boot                                                                                                         | string       |                                                                                                               |
| volume_type                            | General Purpose SSD Volume Type                                                                                                                                               | string       | - gp3<br>- gp2<br>**Default:** gp3                                                                            |
| gateway_maintenance_mode_password_hash | (Optional) Maintenance-mode password for recovery purposes.                                                                                                                    | string       |                                                                                                               |
| custom_tags | (Optional) A map of custom tags as key=value pairs. All tags are added to every resource created by this module (Auto Scaling Group instances, volumes, network interfaces, launch template, and the security group). Gateway IAM role/profile tags apply only with create_asg_per_az=true. | map(string) | `{}` |
| security_rules | List of security rules for ingress and egress.                                                         | list(object({<br/>    direction   = string    <br/>from_port   = any    <br/>to_port     = any <br/>protocol    = any <br/>cidr_blocks = list(any)<br/>}))         | **Default:** []|
| existing_security_group_id | Existing SG ID or list; empty retains the fallback SG. | string or list(string) | `""` |

## Outputs
To display the outputs defined by the module, create an `outputs.tf` file with the following structure:
```hcl
output "autoscale_launch_template_id" {
  value = module.example_module.autoscale_launch_template_id
}
```
| Name                                           | Description                                                       |
|------------------------------------------------|-------------------------------------------------------------------|
| autoscale_autoscaling_group_name               | The name of the deployed AutoScaling Group                        |
| autoscale_autoscaling_group_arn                | The ARN for the deployed AutoScaling Group                        |
| autoscale_autoscaling_group_availability_zones | The AZs on which the Autoscaling Group is configured              |
| autoscale_autoscaling_group_desired_capacity   | The deployed AutoScaling Group's desired capacity; capacity units when weighted_capacity is set, otherwise instances |
| autoscale_autoscaling_group_min_size           | The deployed AutoScaling Group's minimum size; capacity units when weighted_capacity is set, otherwise instances   |
| autoscale_autoscaling_group_max_size           | The deployed AutoScaling Group's maximum size; capacity units when weighted_capacity is set, otherwise instances   |
| autoscale_autoscaling_group_target_group_arns  | The deployed AutoScaling Group's configured target groups         |
| autoscale_autoscaling_group_subnets            | The subnets on which the deployed AutoScaling Group is configured |
| autoscale_launch_template_id                   | The id of the Launch Template                                     |
| autoscale_security_group_id          | The deployed AutoScaling Group's security group id                |
| autoscale_iam_role_name                        | The deployed AutoScaling Group's IAM role name (if created)       |
| autoscale_asg_names | AZ-keyed ASG names |
| gateway_iam_role_name | Shared gateway role name, or null if not created |
| gateway_iam_instance_profile_name | Supplied or created gateway instance-profile name, or null if none configured |

## Per-AZ Auto Scaling Groups

Requires Terraform 1.5+.

- **ASGs:** default: one ASG across selected AZs. With `create_asg_per_az=true`, each `az_instance_types` entry creates one ASG; an empty map creates none.
- **Instance types:** for one ASG, set `gateway_instance_type` (default `c6in.xlarge`) to one type, or to a priority-ordered list of up to 40 type strings or `{instance_type, weighted_capacity}` objects. In per-AZ mode, omit it or set it to `null`, and give each `az_instance_types` entry either `instance_type` or `instance_types`, a list of up to 40 `{instance_type, weighted_capacity}` entries in priority order. With a list, the ASG launches the first type that has capacity and falls back down the list. The per-AZ inputs cannot be combined. Objects accept only `instance_type` and `weighted_capacity`, and names must not have leading or trailing spaces.
- **Weighted capacity:** set `weighted_capacity` (1–999) on every list entry, or on none; in per-AZ mode this covers every AZ. With weights, `minimum_group_size` and `maximum_group_size` count capacity units instead of instances, `maximum_group_size` must be at least the first type's weight, and the ASG may exceed the maximum by up to one instance's weight.
- **Capacity:** each AZ starts at `minimum_group_size` (default 2) and scales up to `maximum_group_size` (default 10). CPU scaling adds one step above 80% or removes one step below 60%, after two 300-second periods, with a 300-second cooldown. A step is one instance, or the first type's weight when weighted.
- **Replacing gateways:** with `enable_instance_refresh=true` (default), a launch template or instance type change starts an instance refresh in each per-AZ ASG, and in one ASG given a type list. New gateways launch and pass health checks before old ones stop, up to 110% of desired capacity at a time, and gateways whose template version and type are still current are kept. One ASG with a single type is never refreshed. Set `false` to leave running gateways in place.
- **Health and updates:** both ASG modes use ELB health checks with a one-hour grace period. Rolling updates in per-AZ mode can temporarily empty a one-instance AZ.
- **IAM:** With no existing profile, per-AZ mode creates one shared gateway role/profile, even with CloudWatch disabled or an empty AZ map. Callers attach application policies using `gateway_iam_role_name`. A nonempty `existing_iam_instance_profile_name` uses the caller's profile instead and creates no gateway IAM resources or CloudWatch policy. CloudWatch permissions are added only to a module-created role when enabled.
- **Naming:** `resource_name_base` stays unchanged, including hyphens. Nonempty explicit names take precedence; an empty base keeps the existing generated names. With a nonempty base, `gateway_name` overrides the launch-template name; `asg_name` controls the single ASG. IAM suffixes are `-GatewayRole` and `-GatewayInstanceProfile`.
- **Tags:** `custom_tags` supplies common tags; `instances_tags` adds or overrides ASG/instance tags. Generated Name, CME and Marketplace tags take precedence.

See [variables.tf](variables.tf) for inputs and the [migration checklist](../gwlb_master/README.md#migration-checklist-one-asg-across-azs-and-one-asg-per-az) before changing an existing deployment.

### Upgrade note

Upgrading adds `custom_tags` to the gateway launch template in place. This tag-only change does not replace gateway instances.
