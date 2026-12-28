// Module: Check Point CloudGuard Network Quick Start Auto Scaling
//Deploy a Check Point CloudGuard Network Security Gateways Auto Scaling Group, an external ALB/NLB, and optionally a Security Management Server and a web server Auto Scaling Group.

// --- Environment ---
variable "prefix" {
  type = string
  description = "(Optional) Instances name prefix"
  default = ""
  validation {
    condition     = length(var.prefix) <= 40
    error_message = "Prefix can not exceed 40 characters."
  }
}
variable "asg_name" {
  type = string
  description = "Autoscaling Group name"
  default = "Check-Point-ASG-tf"
  validation {
    condition     = length(var.asg_name) <= 100
    error_message = "Autoscaling Group name can not exceed 100 characters."
  }
}
// --- General Settings ---
variable "vpc_id" {
  type = string
}
variable "key_name" {
  type = string
  description = "The EC2 Key Pair name to allow SSH access to the instances"
}
variable "enable_volume_encryption" {
  type = bool
  description = "Encrypt Environment instances volume with default AWS KMS key"
  default = true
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
variable "provision_tag" {
  type = string
  description = "The tag is used by the Security Management Server to automatically provision the Security Gateways. Must be up to 12 alphanumeric characters and unique for each Quick Start deployment"
  default = "quickstart"
}
variable "load_balancers_type" {
  type = string
  description = "Use Network Load Balancer if you wish to preserve the source IP address and Application Load Balancer if you wish to use content based routing"
  default = "Network Load Balancer"
}
variable "load_balancer_protocol" {
  type = string
  description = "The protocol to use on the Load Balancer"
}
variable "certificate" {
  type = string
  description = "Amazon Resource Name (ARN) of an HTTPS Certificate, ignored if the selected protocol is HTTP"
}
variable "service_port" {
  type = string
  description = "The external Load Balancer listens to this port. Leave this field blank to use default ports: 80 for HTTP and 443 for HTTPS"
}
variable "admin_shell" {
  type = string
  description = "Set the admin shell to enable advanced command line configuration"
  default = "/etc/cli.sh"
}

// --- Check Point CloudGuard Network Security Gateways Auto Scaling Group Configuration ---
variable "gateways_subnets" {
  type = list(string)
  description = "Select at least 2 public subnets in the VPC. If you choose to deploy a Security Management Server it will be deployed in the first subnet"
}
variable "gateway_instance_type" {
  type = string
  description = "The instance type of the Security Gateways"
  default = "c6in.xlarge"
}
module "validate_gateway_instance_type" {
  source = "../../modules/instance_type"

  chkp_type = "gateway"
  instance_type = var.gateway_instance_type
}
variable "gateways_min_group_size" {
  type = number
  description = "The minimal number of Security Gateways"
  default = 2
}
variable "gateways_max_group_size" {
  type = number
  description = "The maximal number of Security Gateways"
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
  description =  "Gateway version and license"
  default = "R82-BYOL"
}
module "validate_gateway_version" {
  source = "../../modules/version_license"

  chkp_type = "qs_gateway"
  version_license = var.gateway_version
}
variable "gateway_password_hash" {
  type = string
  description = "(Optional) Admin user's password hash (use command 'openssl passwd -6 PASSWORD' to get the PASSWORD's hash)"
  default = ""
  sensitive = true
}
variable "gateway_maintenance_mode_password_hash" {
  description = "(optional) Check Point recommends setting Admin user's password and maintenance-mode password for recovery purposes. For R81.10 the Admin user's password is used also as maintenance-mode password. (To generate a password hash use the command 'grub2-mkpasswd-pbkdf2' on Linux and paste it here)."
  type = string
  default = ""
  sensitive = true
}
variable "gateway_SICKey" {
  type = string
  description = "The Secure Internal Communication key for trusted connection between Check Point components. Choose a random string consisting of at least 8 alphanumeric characters"
  sensitive = true
}
variable "enable_cloudwatch" {
  type = bool
  description = "Report Check Point specific CloudWatch metrics"
  default = false
}

// --- Check Point CloudGuard Network Security Management Server Configuration ---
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
  source = "../../modules/instance_type"

  chkp_type = "management"
  instance_type = var.management_instance_type
}
variable "management_version" {
  type = string
  description =  "The license to install on the Security Management Server"
  default = "R82-BYOL"
}
module "validate_management_version" {
  source = "../../modules/version_license"

  chkp_type = "qs_management"
  version_license = var.management_version
}
variable "management_password_hash" {
  type = string
  description = "(Optional) Admin user's password hash (use command 'openssl passwd -6 PASSWORD' to get the PASSWORD's hash)"
  default = ""
  sensitive = true
}
variable "management_maintenance_mode_password_hash" {
  description = "(optional) Check Point recommends setting Admin user's password and maintenance-mode password for recovery purposes. For R81.10 and below the Admin user's password is used also as maintenance-mode password. (To generate a password hash use the command 'grub2-mkpasswd-pbkdf2' on Linux and paste it here)."
  type = string
  default = ""
  sensitive = true
}
variable "gateways_policy" {
  type = string
  description = "The name of the Security Policy package to be installed on the gateways in the Security Gateways Auto Scaling group"
  default = "Standard"
}
variable "gateways_blades" {
  type = bool
  description = "Turn on the Intrusion Prevention System, Application Control, Anti-Virus and Anti-Bot Blades (additional Blades can be manually turned on later)"
  default = true
}
variable "admin_cidr" {
  type = string
  description = "Allow web, ssh, and graphical clients only from this network to communicate with the Security Management Server"
}
variable "gateways_addresses" {
  type = string
  description = "Allow gateways only from this network to communicate with the Security Management Server"
}

// --- Web Servers Auto Scaling Group Configuration ---
variable "servers_deploy" {
  type = bool
  description = "Select 'true' to deploy web servers and an internal Application Load Balancer. If you select 'false' the other parameters of this section will be ignored"
  default = false
}
variable "servers_subnets" {
  type = list(string)
  description = "Provide at least 2 private subnet IDs in the chosen VPC, separated by commas (e.g. subnet-1234,subnet-5678,subnet-9012)"
}
variable "servers_instance_type" {
  type = string
  description = "The EC2 instance type for the web servers"
  default = "t3.micro"
}
module "validate_servers_instance_type" {
  source = "../../modules/instance_type"

  chkp_type = "server"
  instance_type = var.servers_instance_type
}
variable "server_ami" {
  type = string
  description = "The Amazon Machine Image ID of a preconfigured web server (e.g. ami-1234)"
}
variable "security_rules" {
  description = "List of security rules for ingress and egress"
  type        = list(object({
    direction   = string  # "ingress" or "egress"
    from_port   = number
    to_port     = number
    protocol    = string
    cidr_blocks = list(string)
  }))
  default = []
}
variable "servers_metadata_imdsv2_required" {
  type = bool
  description = "Enforce IMDSv2 (http_tokens=\"required\") on the server instances - mitigates SSRF-based IAM credential theft. Limitations when true: AWS SDKs older than 2020 and bare IMDSv1 curl scripts fail; containerized workloads using bridge networking may lose IMDS access (default http_put_response_hop_limit=1). SDK compatibility list: https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/configuring-instance-metadata-service.html#use-a-supported-sdk-version-for-imdsv2"
  default = true
}
variable "servers_enable_volume_encryption" {
  type = bool
  description = "Encrypt the root EBS volume (/dev/xvda) of the server instances with the default aws/ebs KMS key. Limitations when true: only encrypts AMIs whose root device is /dev/xvda (Windows /dev/sda1 and older paravirt Linux get a phantom volume while the actual root stays unencrypted); no CMEK support (no kms_key_id variable); aws/ebs-encrypted snapshots cannot be shared cross-account directly; not retroactive - only newly-launched instances are encrypted."
  default = true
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
