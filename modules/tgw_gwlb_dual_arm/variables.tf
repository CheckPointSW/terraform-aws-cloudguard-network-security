// Module: Check Point CloudGuard Network Gateway Load Balancer into an existing VPC

// ---VPC Network Configuration ---
variable "vpc_id" {
  type = string
}
variable "internet_gateway_id" {
  type = string
  description = "VPC's Internet Gateway Id (e.g. igw-123a4567)"
}
variable "availability_zones"{
  type = list(string)
  description = "The Availability Zones (AZs) to use for the subnets in the VPC. Select two (the logical order is preserved)"
}
variable "number_of_AZs" {
  type = number
  description = "Number of Availability Zones to use in the VPC. This must match your selections in the list of Availability Zones parameter"
  default = 2
}
resource "null_resource" "availability_zones_validation1" {
  count = var.number_of_AZs == length(var.availability_zones) ? 0 : "variable availability_zones list size must be equal to variable num_of_AZs"
}

variable "gateways_private_subnets" {
  type = list(string)
  description = "Select at least 2 private subnets in the VPC. If you choose to deploy a Security Management Server it will be deployed in the first subnet"
}
variable "gateways_public_subnets" {
  type = list(string)
  description = "Select at least 2 public subnets in the VPC. If you choose to deploy a Security Management Server it will be deployed in the first subnet"
}

variable "transit_gateway_attachment_subnet_1_id" {
  type = string
  description = "The TGW attachment subnet ID located in the 1st Availability Zone"
}
variable "transit_gateway_attachment_subnet_2_id" {
  type = string
  description = "The TGW attachment subnet ID located in the 2st Availability Zone"
}
variable "transit_gateway_attachment_subnet_3_id" {
  type = string
  description = "The TGW attachment subnet ID located in the 3st Availability Zone"
  default = ""
}
variable "transit_gateway_attachment_subnet_4_id" {
  type = string
  description = "The TGW attachment subnet ID located in the 4st Availability Zone"
  default = ""
}
variable "gwlbe_subnet_1_cidr" {
  type = string
  description = "CIDR block for Gateway Loadbalancer endpoint subnet 1 located in the 1st Availability Zone"
  default = "10.0.14.0/24"
}
variable "gwlbe_subnet_2_cidr" {
  type = string
  description = "CIDR block for Gateway Loadbalancer endpoint subnet 2 located in the 2st Availability Zone"
  default = "10.0.24.0/24"
}
variable "gwlbe_subnet_3_cidr" {
  type = string
  description = "CIDR block for Gateway Loadbalancer endpoint subnet 3 located in the 3st Availability Zone"
  default = "10.0.34.0/24"
}
variable "gwlbe_subnet_4_cidr" {
  type = string
  description = "CIDR block for Gateway Loadbalancer endpoint subnet 4 located in the 4st Availability Zone"
  default = "10.0.44.0/24"
}
variable "management_subnet_cidr" {
  type = string
  description = "CIDR block for Management subnet"
  default = "10.0.55.0/24"
}
// --- General Settings ---
variable "key_name" {
  type = string
  description = "The EC2 Key Pair name to allow SSH access to the instances"
}
variable "enable_volume_encryption" {
  type = bool
  description = "Encrypt Environment instances volume with default AWS KMS key"
  default = true
}
variable "volume_size" {
  type = number
  description = "Root volume size (GB) - minimum 100"
  default = 200
}
resource "null_resource" "volume_size_too_small" {
  // Will fail if var.volume_size is less than 100
  count = var.volume_size >= 100 ? 0 : "variable volume_size must be at least 100"
}
variable "volume_type" {
  type = string
  description = "General Purpose SSD Volume Type"
  default = "gp3"
}
variable "enable_instance_connect" {
  type = bool
  description = "Enable SSH connection over AWS web console"
  default = false
}
variable "disable_instance_termination" {
  type = bool
  description = "Prevents an instance from accidental termination"
  default = false
}
variable "metadata_imdsv2_required" {
  type = bool
  description = "Set true to deploy the instance with metadata v2 token required"
  default = true
}
variable "allow_upload_download" {
  type = bool
  description = "Automatically download Blade Contracts and other important data. Improve product experience by sending data to Check Point"
  default = true
}
variable "management_server" {
  type = string
  description = "The name that represents the Security Management Server in the automatic provisioning configuration."
  default = "gwlb-management-server"
}
variable "configuration_template" {
  type = string
  description = "A name of a gateway configuration template in the automatic provisioning configuration."
  default = "gwlb-ASG-configuration"
  validation {
    condition     = length(var.configuration_template) < 31
    error_message = "The configuration_template name can not exceed 30 characters"
  }
}
variable "admin_shell" {
  type = string
  description = "Set the admin shell to enable advanced command line configuration"
  default = "/etc/cli.sh"
}

// --- Gateway Load Balancer Configuration ---

variable "deployment_prefix" {
  type = string
  description = "Prefix for all resource names (ASG, GWLB, Target Group, Gateway). Will have suffixes added: -asg-tf, -gwlb-tf, -tg-tf, -gateway-tf"
  default = "chkp"
  validation {
    condition     = length(var.deployment_prefix) <= 20
    error_message = "deployment_prefix must be at most 20 characters to allow for suffixes."
  }
}
variable "enable_cross_zone_load_balancing" {
  type = bool
  description =  "Select 'true' to enable cross-az load balancing. NOTE! this may cause a spike in cross-az charges."
  default = true
}

// --- Check Point CloudGuard IaaS Security Gateways Auto Scaling Group Configuration ---

variable "gateway_instance_type" {
  type = string
  description = "The EC2 instance type for the Security Gateways."
  default = "c6in.xlarge"
}
module "validate_instance_type" {
  source = "../instance_type"

  chkp_type = "gateway"
  instance_type = var.gateway_instance_type
}
variable "minimum_group_size" {
  type = number
  description = "The minimal number of Security Gateways."
  default = 2
}
variable "maximum_group_size" {
  type = number
  description = "The maximal number of Security Gateways."
  default = 10
}
variable "scale_out_cpu_threshold" {
  type        = number
  description = "Scale out by one Security Gateway when the Auto Scaling group's average CPU utilization (%) stays above this value for 10 minutes. Keep scale_in_cpu_threshold at least 20 points lower to avoid flapping, e.g. 80/60 (default) or 70/45 for sustained large flows"
  default     = 80
  validation {
    condition     = var.scale_out_cpu_threshold >= 0 && var.scale_out_cpu_threshold <= 100
    error_message = "The scale_out_cpu_threshold value must be between 0 and 100."
  }
}
variable "scale_in_cpu_threshold" {
  type        = number
  description = "Scale in by one Security Gateway when the Auto Scaling group's average CPU utilization (%) stays below this value for 10 minutes. Must be lower than scale_out_cpu_threshold (checked at plan time); keep it at least 20 points lower to avoid flapping, e.g. 80/60 (default) or 70/45 for sustained large flows"
  default     = 60
  validation {
    condition     = var.scale_in_cpu_threshold >= 0 && var.scale_in_cpu_threshold <= 100
    error_message = "The scale_in_cpu_threshold value must be between 0 and 100."
  }
}
variable "scale_out_cooldown" {
  type        = number
  description = "Seconds the ASG waits after a scale-out before it scales again. Set it longer than a new Security Gateway takes to handle traffic, so one CPU spike does not add two gateways"
  default     = 300
  validation {
    condition     = var.scale_out_cooldown >= 0 && floor(var.scale_out_cooldown) == var.scale_out_cooldown
    error_message = "The scale_out_cooldown value must be a whole number of seconds, 0 or more."
  }
}
variable "gateway_version" {
  type = string
  description =  "The version and license to install on the Security Gateways."
  default = "R82.10-BYOL"
}
module "validate_gateway_version" {
  source = "../version_license"

  chkp_type = "gwlb_gw"
  version_license = var.gateway_version
}
variable "gateway_password_hash" {
  type = string
  description = "(Optional) Admin user's password hash (use command 'openssl passwd -6 PASSWORD' to get the PASSWORD's hash)"
  default = ""
  sensitive = true
}
variable "gateway_maintenance_mode_password_hash" {
  description = "Maintenance mode password hash for the gateway instances, relevant only for R81.20 and higher versions"
  type = string
  default = ""
  sensitive = true
}
variable "gateway_SICKey" {
  type = string
  description = "The Secure Internal Communication key for trusted connection between Check Point components (at least 8 alphanumeric characters)"
  sensitive = true
}

variable "gateways_provision_address_type" {
  type = string
  description = "Determines if the gateways are provisioned using their private or public address"
  default = "private"
}

variable "enable_cloudwatch" {
  type = bool
  description = "Report Check Point specific CloudWatch metrics."
  default = false
}

variable "geneve_metadata_timeout" {
  description = "GENEVE metadata timeout in seconds. Applied at gateway boot."
  type        = number
  default     = 5

  validation {
    condition     = contains(range(351), coalesce(var.geneve_metadata_timeout, 5))
    error_message = "The GENEVE metadata timeout must be a whole number from 0 to 350 seconds."
  }
}

variable "gateway_bootstrap_script" {
  type = string
  description = "(Optional) An optional script with semicolon (;) separated commands to run on the initial boot"
  default = ""
}

// --- Check Point CloudGuard IaaS Security Management Server Configuration ---

variable "management_deploy" {
  type = bool
  description = "Select 'false' to use an existing Security Management Server or to deploy one later and to ignore the other parameters of this section"
  default = true
}
variable "management_instance_type" {
  type = string
  description = "The EC2 instance type of the Security Management Server"
  default = "m5.xlarge"
}
module "validate_management_instance_type" {
  source = "../instance_type"

  chkp_type = "management"
  instance_type = var.management_instance_type
}
variable "management_version" {
  type = string
  description =  "The license to install on the Security Management Server"
  default = "R82.10-BYOL"
}
module "validate_management_version" {
  source = "../version_license"

  chkp_type = "management"
  version_license = var.management_version
}
variable "management_password_hash" {
  type = string
  description = "(Optional) Admin user's password hash (use command 'openssl passwd -6 PASSWORD' to get the PASSWORD's hash)"
  default = ""
  sensitive = true
}
variable "management_maintenance_mode_password_hash" {
  description = "Maintenance mode password hash for the management instance, relevant only for R81.20 and higher versions"
  type = string
  default = ""
  sensitive = true
}
variable "gateways_policy" {
  type = string
  description = "The name of the Security Policy package to be installed on the gateways in the Security Gateways Auto Scaling group"
  default = "Standard"
}
variable "gateway_management" {
  type = string
  description = "Select 'Over the internet' if any of the gateways you wish to manage are not directly accessed via their private IP address."
  default = "Locally managed"
}
variable "admin_cidr" {
  type = string
  description = "Allow web, ssh, and graphical clients only from this network to communicate with the Security Management Server"
}
variable "gateways_addresses" {
  type = string
  description = "Allow gateways only from this network to communicate with the Security Management Server"
}
variable "lambda_auto_update" {
  type = bool
  description = "When true, the Lambda function will always check for the newest version from S3 on each execution and update the environment variable. When false (default), the Lambda will pin to the latest version on first run and stay with it."
  default = false
}
variable "lambda_code_s3_bucket" {
  type = string
  description = "(Optional) Name of an S3 bucket holding the dual-arm lifecycle handler code. Leave empty to use the Check Point bucket. Set this to a bucket in the deployment region when cross-region S3 access is blocked. The bucket and key are a deploy-time choice - changing the bucket or key on an existing deployment will break gateway launches, so destroy and re-apply, or use a new workspace. Enable versioning on the bucket to keep the pinned-version behavior, and do not expire noncurrent versions of the object."
  default = ""
  validation {
    condition     = can(regex("^([a-z0-9][a-z0-9.-]{1,61}[a-z0-9])?$", var.lambda_code_s3_bucket))
    error_message = "The lambda_code_s3_bucket must be a valid S3 bucket name or left empty."
  }
}
variable "lambda_code_s3_key" {
  type = string
  description = "(Optional) Object key of the dual-arm lifecycle handler code inside lambda_code_s3_bucket. Leave empty to use the default key, gwlb/dual_arm_lifecycle_handler.py. Like lambda_code_s3_bucket, this is a deploy-time choice - changing the bucket or key on an existing deployment will break gateway launches, so destroy and re-apply, or use a new workspace."
  default = ""
  validation {
    condition     = can(regex("^([^/*?][^*?]*\\.py)?$", var.lambda_code_s3_key))
    error_message = "The lambda_code_s3_key must be a .py object key without a leading slash and without the wildcard characters * or ?, or left empty."
  }
}
variable "ipam_pool_id" {
  type = string
  description = "(Optional) The ID of an IPAM pool to allocate Elastic IPs from. If not provided, EIPs will be allocated from Amazon's pool of public IPv4 addresses."
  default = ""
}
variable "ip_mode" {
  type = string
  description = "IP mode of AWS resources."
  default = "IPv4"
  validation {
    condition     = contains(["IPv4", "DualStack"], var.ip_mode)
    error_message = "The ip_mode value must be one of: IPv4 or DualStack."
  }
}
variable "gateways_security_rules" {
  description = "List of security rules for ingress and egress for gateway instances"
  type        = list(object({
    direction   = string  # "ingress" or "egress"
    from_port   = number
    to_port     = number
    protocol    = string
    cidr_blocks = list(string)
  }))
  default = []
}
variable "management_security_rules" {
  description = "List of security rules for ingress and egress for management instance"
  type        = list(object({
    direction   = string  # "ingress" or "egress"
    from_port   = number
    to_port     = number
    protocol    = string
    cidr_blocks = list(string)
  }))
  default = []
}
variable "custom_tags" {
  type = map(string)
  description = "(Optional) A map of custom tags as key=value pairs. All tags are added to every resource created by this module (GWLBe/management/TGW-attachment subnets and route tables, VPC endpoints) and to the dual-arm Gateway Load Balancer resources it deploys. Note: the second network interface and Elastic IP attached at runtime by the dual-arm Lambda are not covered."
  default = {}
}
variable "existing_security_group_id" {
  type = string
  description = "(Optional) The ID of an existing Security Group to use (e.g. sg-0123456789abcdef0). If empty, a new Security Group open to all traffic (0.0.0.0/0) will be created"
  default = ""
  validation {
    condition     = can(regex("^(sg-[0-9a-f]{8,17})?$", var.existing_security_group_id))
    error_message = "The existing_security_group_id must be a valid Security Group ID (e.g. sg-0123456789abcdef0) or left empty."
  }
}
variable "product_code" {
  type = string
  description = "AWS Marketplace product code for PRM resource tagging (applied as aws-apn-id = pc:<product_code>). Pass only the code, without the 'pc:' prefix; leave empty to disable PRM tagging."
  default = ""
}
