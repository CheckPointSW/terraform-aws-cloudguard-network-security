# Check Point CloudGuard Network Quick Start Auto Scaling Master Terraform module for AWS

> [!IMPORTANT]
> **Supported versions**
>
> The Quick Start solution is supported on **R82 and below** only.
> R82.10 and above are not supported - use the
> [`autoscale`](https://registry.terraform.io/modules/checkpointsw/cloudguard-network-security/aws/latest/submodules/autoscale)
> modules instead.

Terraform module which deploys a Check Point CloudGuard Network Security Gateway Auto Scaling Group, an external ALB/NLB, and optionally a Security Management Server and a web server Auto Scaling Group in a new VPC.

These types of Terraform resources are supported:
* [VPC](https://www.terraform.io/docs/providers/aws/r/vpc.html)
* [Subnet](https://www.terraform.io/docs/providers/aws/r/subnet.html)
* [Route](https://www.terraform.io/docs/providers/aws/r/route.html)
* [Security Group](https://www.terraform.io/docs/providers/aws/r/security_group.html)
* [Load Balancer](https://www.terraform.io/docs/providers/aws/r/lb.html)
* [Load Balancer Target Group](https://www.terraform.io/docs/providers/aws/r/lb_target_group.html)
* [Launch template](https://www.terraform.io/docs/providers/aws/r/launch_template.html)
* [Auto Scaling Group](https://www.terraform.io/docs/providers/aws/r/autoscaling_group.html)
* [AWS Instance](https://www.terraform.io/docs/providers/aws/r/instance.html)
* [IAM Role](https://www.terraform.io/docs/providers/aws/r/iam_role.html) - conditional creation

See the [Check Point CloudGuard Auto Scaling on AWS](https://aws.amazon.com/quickstart/architecture/check-point-cloudguard/) for additional information

This solution uses the following modules:
- qs_autoscale
- autoscale
- management
- cme_iam_role
- vpc

## Usage
Follow best practices for using CGNS modules on [the root page](https://registry.terraform.io/modules/checkpointsw/cloudguard-network-security/aws/latest#:~:text=Best%20Practices%20for%20Using%20Our%20Modules).

**Example:**
```
provider "aws" {}

module "example_module" {

    source  = "CheckPointSW/cloudguard-network-security/aws//examples/qs_autoscale_master"
    version = "1.2.1"

    
    // --- Environment ---
    prefix = "TF"
    asg_name = "asg-qs"

    // --- Network Configuration ---
    vpc_cidr = "10.0.0.0/16"
    public_subnets_map = {
      "us-east-1a" = 1
      "us-east-1b" = 2
    }
    private_subnets_map = {
      "us-east-1a" = 3
      "us-east-1b" = 4
    }
    subnets_bit_length = 8

    // --- General Settings ---
    key_name = "publickey"
    enable_volume_encryption = true
    enable_instance_connect = false
    disable_instance_termination = false
    allow_upload_download = true
    provision_tag = "quickstart"
    load_balancers_type = "Network Load Balancer"
    load_balancer_protocol = "TCP"
    certificate = "arn:aws:iam::12345678:server-certificate/certificate"
    service_port = "80"
    admin_shell = "/etc/cli.sh"

    // --- Check Point CloudGuard Network Security Gateways Auto Scaling Group Configuration ---
    gateway_instance_type = "c5.xlarge"
    gateways_min_group_size = 2
    gateways_max_group_size = 8
    scale_out_cpu_threshold = 80
    scale_in_cpu_threshold = 60
    scale_out_cooldown = 300
    gateway_version = "R82-BYOL"
    gateway_password_hash = ""
    gateway_maintenance_mode_password_hash = "" # For R81.10 the gateway_password_hash is used also as maintenance-mode password.
    gateway_SICKey = "12345678"
    enable_cloudwatch = false

    // --- Check Point CloudGuard Network Security Management Server Configuration ---
    management_deploy = true
    management_instance_type = "m5.xlarge"
    management_version = "R82-BYOL"
    management_password_hash = ""
    management_maintenance_mode_password_hash = "" # For R81.10 the management_password_hash is used also as maintenance-mode password.
    gateways_policy = "Standard"
    gateways_blades = true
    admin_cidr = "0.0.0.0/0"
    gateways_addresses = "0.0.0.0/0"

    // --- Web Servers Auto Scaling Group Configuration ---
    servers_deploy = true
    servers_instance_type = "t3.micro"
    server_ami = "ami-12345abc"
  }
```

- Conditional creation
  - To enable cloudwatch for ASG:
  ```
  enable_cloudwatch = true
  ```
  Note: enabling cloudwatch will automatically create IAM role with cloudwatch:PutMetricData permission
  - To deploy Security Management Server:
  ```
  management_deploy = true
  ```
  - To deploy web servers:
  ```
  servers_deploy = true
  ```
  - To create an ASG configuration without a proxy ELB:
  ```
  proxy_elb_type= "none"
  ```


## Inputs
| Name                                   | Description                                                                                                                                                                   | Type         | Allowed Values                                                                                                             |
|----------------------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|--------------|---------------------------------------------------------------------------------------------------------------------------|
| prefix                                 | (Optional) Instances name prefix                                                                                                                                              | string       |                                                                                                                        |
| asg_name                               | Autoscaling Group name                                                                                                                                                        | string       |                                                                                                                        |
| vpc_cidr                               | The CIDR block of the VPC                                                                                                                                                     | string       |                                                                                                                        |
| public_subnets_map                     | Map of pairs {availability-zone = subnet-suffix-number}. Each entry creates a subnet. Minimum 2 pairs (e.g., {"us-east-1a" = 1})                                              | map          |                                                                                                                        |
| private_subnets_map                    | Map of pairs {availability-zone = subnet-suffix-number}. Each entry creates a subnet. Minimum 2 pairs (e.g., {"us-east-1a" = 2})                                              | map          |                                                                                                                        |
| subnets_bit_length                     | Number of additional bits to extend the VPC CIDR. For example, if given a VPC CIDR ending in /16 and a value of 4, resulting subnet length will be /20                         | number       |                                                                                                                        |
| key_name                               | The EC2 Key Pair name to allow SSH access to the instances                                                                                                                   | string       |                                                                                                                        |
| enable_volume_encryption               | Encrypt Environment instances volume with default AWS KMS key                                                                                                                | bool         | true/false<br>**Default:** true                                                                                          |
| enable_instance_connect                | Enable SSH connection over AWS web console. Supporting regions can be found [here](https://aws.amazon.com/about-aws/whats-new/2019/06/introducing-amazon-ec2-instance-connect/) | bool         | true/false<br>**Default:** false                                                                                         |
| disable_instance_termination           | Prevents accidental instance termination. Note: Once true, terraform destroy won't work properly                                                                               | bool         | true/false<br>**Default:** false                                                                                         |
| metadata_imdsv2_required               | Set to true to deploy the instance with metadata v2 token required                                                                                                           | bool         | true/false<br>**Default:** true                                                                                          |
| allow_upload_download                  | Automatically download Blade Contracts and other important data to improve the product experience                                                                             | bool         | true/false<br>**Default:** true                                                                                          |
| provision_tag                          | Tag used by the Security Management Server to provision Security Gateways automatically                                                                                      | string       | <br>**Default:** quickstart                                                                                           |
| load_balancers_type                    | Use Network Load Balancer to preserve source IP address or Application Load Balancer for content-based routing                                                                | string       | - Network Load Balancer<br>- Application Load Balancer<br>**Default:** Network Load Balancer                              |
| load_balancer_protocol                 | Protocol to use on the Load Balancer                                                                                                                                          | string       | - TCP<br>- TLS<br>- UDP<br>- TCP_UDP<br>- HTTP (Application Load Balancer)<br>- HTTPS (Application Load Balancer)<br>**Default:** TCP |
| certificate                            | Amazon Resource Name (ARN) of an HTTPS Certificate. Ignored if the selected protocol is HTTP                                                                                  | string       |                                                                                                                        |
| service_port                           | Port the Load Balancer listens to externally. Leave blank for defaults: 80 for HTTP, 443 for HTTPS                                                                           | string       |                                                                                                                        |
| admin_shell                            | Admin shell configuration for advanced command-line access                                                                                                                   | string       | - /etc/cli.sh<br>- /bin/bash<br>- /bin/csh<br>- /bin/tcsh<br>**Default:** /etc/cli.sh                                     |
| gateways_subnets                       | At least 2 public subnets in the VPC. Security Management Server (if deployed) will reside in the first subnet                                                               | list(string) |                                                                                                                        |
| gateway_instance_type                  | Instance type for the Security Gateways                                                                                                                                       | string       | - c5.large<br/>- c5.xlarge<br/>- c5.2xlarge<br/>- c5.4xlarge<br/>- c5.9xlarge<br/>- c5.12xlarge<br/>- c5.18xlarge<br/>- c5.24xlarge<br/>- c5n.large<br/>- c5n.xlarge<br/>- c5n.2xlarge<br/>- c5n.4xlarge<br/>- c5n.9xlarge<br/>- c5n.18xlarge<br/>- c5d.large<br/>- c5d.xlarge<br/>- c5d.2xlarge<br/>- c5d.4xlarge<br/>- c5d.9xlarge<br/>- c5d.12xlarge<br/>- c5d.18xlarge<br/>- c5d.24xlarge<br/>- m5.large<br/>- m5.xlarge<br/>- m5.2xlarge<br/>- m5.4xlarge<br/>- m5.8xlarge<br/>- m5.12xlarge<br/>- m5.16xlarge<br/>- m5.24xlarge<br/>- m6i.large<br/>- m6i.xlarge<br/>- m6i.2xlarge<br/>- m6i.4xlarge<br/>- m6i.8xlarge<br/>- m6i.12xlarge<br/>- m6i.16xlarge<br/>- m6i.24xlarge<br/>- m6i.32xlarge<br/>- c6i.large<br/>- c6i.xlarge<br/>- c6i.2xlarge<br/>- c6i.4xlarge<br/>- c6i.8xlarge<br/>- c6i.12xlarge<br/>- c6i.16xlarge<br/>- c6i.24xlarge<br/>- c6i.32xlarge<br/>- c6in.large<br/>- c6in.xlarge<br/>- c6in.2xlarge<br/>- c6in.4xlarge<br/>- c6in.8xlarge<br/>- c6in.12xlarge<br/>- c6in.16xlarge<br/>- c6in.24xlarge<br/>- c6in.32xlarge<br/>- r5.large<br/>- r5.xlarge<br/>- r5.2xlarge<br/>- r5.4xlarge<br/>- r5.8xlarge<br/>- r5.12xlarge<br/>- r5.16xlarge<br/>- r5.24xlarge<br/>- r5a.large<br/>- r5a.xlarge<br/>- r5a.2xlarge<br/>- r5a.4xlarge<br/>- r5a.8xlarge<br/>- r5a.12xlarge<br/>- r5a.16xlarge<br/>- r5a.24xlarge<br/>- r5b.large<br/>- r5b.xlarge<br/>- r5b.2xlarge<br/>- r5b.4xlarge<br/>- r5b.8xlarge<br/>- r5b.12xlarge<br/>- r5b.16xlarge<br/>- r5b.24xlarge<br/>- r5n.large<br/>- r5n.xlarge<br/>- r5n.2xlarge<br/>- r5n.4xlarge<br/>- r5n.8xlarge<br/>- r5n.12xlarge<br/>- r5n.16xlarge<br/>- r5n.24xlarge<br/>- r6i.large<br/>- r6i.xlarge<br/>- r6i.2xlarge<br/>- r6i.4xlarge<br/>- r6i.8xlarge<br/>- r6i.12xlarge<br/>- r6i.16xlarge<br/>- r6i.24xlarge<br/>- r6i.32xlarge<br/>- m6a.large<br/>- m6a.xlarge<br/>- m6a.2xlarge<br/>- m6a.4xlarge<br/>- m6a.8xlarge<br/>- m6a.12xlarge<br/>- m6a.16xlarge<br/>- m6a.24xlarge<br/>- m6a.32xlarge<br/>- m6a.48xlarge<br/>- r7a.xlarge<br/>- r7a.2xlarge<br/>- r7a.4xlarge<br/>- r7a.8xlarge<br/>- r7a.12xlarge<br/>- r7a.16xlarge<br/>- r7a.24xlarge<br/>- r7a.32xlarge<br/>- r7a.48xlarge<br/>- c7a.large<br/>- c7a.xlarge<br/>- c7a.2xlarge<br/>- c7a.4xlarge<br/>- c7a.8xlarge<br/>- c7a.12xlarge<br/>- c7a.16xlarge<br/>- c7a.24xlarge<br/>- c7a.32xlarge<br/>- c7a.48xlarge<br/>- c7a.metal-48xl<br/>- c8a.large<br/>- c8a.xlarge<br/>- c8a.2xlarge<br/>- c8a.4xlarge<br/>- c8a.8xlarge<br/>- c8a.12xlarge<br/>- c8a.16xlarge<br/>- c8a.24xlarge<br/>- c8a.48xlarge<br/>- c8a.metal-24xl<br/>- c8a.metal-48xl<br/>- c7i.large<br/>- c7i.xlarge<br/>- c7i.2xlarge<br/>- c7i.4xlarge<br/>- c7i.8xlarge<br/>- c7i.12xlarge<br/>- c7i.16xlarge<br/>- c7i.24xlarge<br/>- c7i.32xlarge<br/>- c7i.48xlarge<br/>- c7i.metal-24xl<br/>- c7i.metal-48xl<br/>- c7i-flex.large<br/>- c7i-flex.xlarge<br/>- c7i-flex.2xlarge<br/>- c7i-flex.4xlarge<br/>- c7i-flex.8xlarge<br/>- c7i-flex.12xlarge<br/>- c7i-flex.16xlarge<br/>- m7a.large<br/>- m7a.xlarge<br/>- m7a.2xlarge<br/>- m7a.4xlarge<br/>- m7a.8xlarge<br/>- m7a.12xlarge<br/>- m7a.16xlarge<br/>- m7a.24xlarge<br/>- m7a.32xlarge<br/>- m7a.48xlarge<br/>- m7i.large<br/>- m7i.xlarge<br/>- m7i.2xlarge<br/>- m7i.4xlarge<br/>- m7i.8xlarge<br/>- m7i.12xlarge<br/>- m7i.16xlarge<br/>- m7i.24xlarge<br/>- m7i.48xlarge<br/>- m7i.metal-24xl<br/>- m7i.metal-48xl<br/>- r7i.large<br/>- r7i.xlarge<br/>- r7i.2xlarge<br/>- r7i.4xlarge<br/>- r7i.8xlarge<br/>- r7i.12xlarge<br/>- r7i.16xlarge<br/>- r7i.24xlarge<br/>- r7i.48xlarge<br/>- r7i.metal-24xl<br/>- r7i.metal-48xl<br/>- r7iz.large<br/>- r7iz.xlarge<br/>- r7iz.2xlarge<br/>- r7iz.4xlarge<br/>- r7iz.8xlarge<br/>- r7iz.12xlarge<br/>- r7iz.16xlarge<br/>- r7iz.32xlarge<br/>- r7iz.metal-16xl<br/>- r7iz.metal-32xl<br/>- c8i.large<br/>- c8i.xlarge<br/>- c8i.2xlarge<br/>- c8i.4xlarge<br/>- c8i.8xlarge<br/>- c8i.12xlarge<br/>- c8i.16xlarge<br/>- c8i.24xlarge<br/>- c8i.32xlarge<br/>- c8i.48xlarge<br/>- c8i.96xlarge<br/>- c8i.metal-48xl<br/>- c8i.metal-96xl<br/>- c8in.large<br/>- c8in.xlarge<br/>- c8in.2xlarge<br/>- c8in.4xlarge<br/>- c8in.8xlarge<br/>- c8in.12xlarge<br/>- c8in.16xlarge<br/>- c8in.24xlarge<br/>- c8in.32xlarge<br/>- c8in.48xlarge<br/>- c8in.96xlarge<br/>- c8ine.large<br/>- c8ine.xlarge<br/>- c8ine.2xlarge<br/>- c8ine.4xlarge<br/>- c8ine.8xlarge<br/>- c8ine.12xlarge<br/>- m8ine.large<br/>- m8ine.xlarge<br/>- m8ine.2xlarge<br/>- m8ine.4xlarge<br/>- m8ine.8xlarge<br/>- m8ine.12xlarge<br/>- m8i-flex.large<br/>- m8i-flex.xlarge<br/>- m8i-flex.2xlarge<br/>- m8i-flex.4xlarge<br/>- m8i-flex.8xlarge<br/>- m8i-flex.12xlarge<br/>- m8i-flex.16xlarge<br/>- m8i.large<br/>- m8i.xlarge<br/>- m8i.2xlarge<br/>- m8i.4xlarge<br/>- m8i.8xlarge<br/>- m8i.12xlarge<br/>- m8i.16xlarge<br/>- m8i.24xlarge<br/>- m8i.32xlarge<br/>- m8i.48xlarge<br/>- m8i.96xlarge<br/>- m8i.metal-48xl<br/>- m8i.metal-96xl<br/>- r8i.large<br/>- r8i.xlarge<br/>- r8i.2xlarge<br/>- r8i.4xlarge<br/>- r8i.8xlarge<br/>- r8i.12xlarge<br/>- r8i.16xlarge<br/>- r8i.24xlarge<br/>- r8i.32xlarge<br/>- r8i.48xlarge<br/>- r8i.96xlarge<br/>- r8i.metal-48xl<br/>- r8i.metal-96xl<br/>- m8a.large<br/>- m8a.xlarge<br/>- m8a.2xlarge<br/>- m8a.4xlarge<br/>- m8a.8xlarge<br/>- m8a.12xlarge<br/>- m8a.16xlarge<br/>- m8a.24xlarge<br/>- m8a.48xlarge<br/>- r8a.xlarge<br/>- r8a.2xlarge<br/>- r8a.4xlarge<br/>- r8a.8xlarge<br/>- r8a.12xlarge<br/>- r8a.16xlarge<br/>- r8a.24xlarge<br/>- r8a.48xlarge<br/><br/>**Default:** c6in.xlarge |
| gateways_min_group_size                | Minimum number of Security Gateways                                                                                                                                          | number       | <br>**Default:** 2                                                                                                    |
| gateways_max_group_size                | Maximum number of Security Gateways                                                                                                                                          | number       | <br>**Default:** 10                                                                                                   |
| scale_out_cpu_threshold                | Scale out by one Security Gateway when the Auto Scaling group's average CPU utilization (%) stays above this value for 10 minutes. Keep scale_in_cpu_threshold at least 20 points lower to avoid flapping, e.g. 80/60 (default) or 70/45 for sustained large flows | number       | 0 - 100 <br>**Default:** 80                                                                                           |
| scale_in_cpu_threshold                 | Scale in by one Security Gateway when the Auto Scaling group's average CPU utilization (%) stays below this value for 10 minutes. Must be lower than scale_out_cpu_threshold (checked at plan time); keep it at least 20 points lower to avoid flapping, e.g. 80/60 (default) or 70/45 for sustained large flows | number       | 0 - 100 <br>**Default:** 60                                                                                           |
| scale_out_cooldown                     | Seconds the ASG waits after a scale-out before it scales again. Set it longer than a new Security Gateway takes to handle traffic, so one CPU spike does not add two gateways | number       | 0 or more, in seconds <br>**Default:** 300                                                                            |
| gateway_version                        | Gateway version and license                                                                                                                                                  | string       | - R81.20-BYOL<br>- R81.20-PAYG-NGTP<br>- R81.20-PAYG-NGTX<br>- R82-BYOL<br>- R82-PAYG-NGTP<br>- R82-PAYG-NGTX<br>**Default:** R82-BYOL                                             |
| gateway_SIC_Key                        | Secure Internal Communication key for trusted connection between Check Point components                                                                                       | string       | <br>**Default:** 12345678                                                                                             |
| enable_cloudwatch                      | Report Check Point specific CloudWatch metrics                                                                                                                              | bool         | true/false<br>**Default:** false                                                                                        |
| servers_deploy                         | Deploy web servers and an internal Application Load Balancer. 'False' ignores related parameters                                                                              | bool         | true/false<br>**Default:** false                                                                                        |
| servers_instance_type                  | EC2 instance type for web servers                                                                                                                                             | string       | - t3.nano <br/> - t3.micro <br/> - t3.small <br/> - t3.medium <br/> - t3.large <br/> - t3.xlarge <br/> - t3.2xlarge**Default:** t3.micro                                                        |
| server_ami                             | Amazon Machine Image ID of a preconfigured web server (e.g., ami-0dc7dc63)                                                                                                   | string       |                                                                                                                        |
| servers_metadata_imdsv2_required       | Enforce IMDSv2 (`http_tokens="required"`) on the server instances - mitigates SSRF-based IAM credential theft. Limitations when true: AWS SDKs older than 2020 and bare IMDSv1 curl scripts fail; containerized workloads using bridge networking may lose IMDS access (default `http_put_response_hop_limit=1`). [SDK compatibility list](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/configuring-instance-metadata-service.html#use-a-supported-sdk-version-for-imdsv2) | bool         | true/false<br>**Default:** true |
| servers_enable_volume_encryption       | Encrypt the root EBS volume (`/dev/xvda`) of the server instances with the default `aws/ebs` KMS key. Limitations when true: only encrypts AMIs whose root device is `/dev/xvda` (Windows `/dev/sda1` and older paravirt Linux get a phantom volume while the actual root stays unencrypted); no CMEK support (no `kms_key_id` variable); `aws/ebs`-encrypted snapshots cannot be shared cross-account directly; not retroactive - only newly-launched instances are encrypted. | bool         | true/false<br>**Default:** true |
 security_rules | List of security rules for ingress and egress.                                                         | list(object({<br/>    direction   = string    <br/>from_port   = any    <br/>to_port     = any <br/>protocol    = any <br/>cidr_blocks = list(any)<br/>}))         | **Default:** []|




## Outputs
To display the outputs defined by the module, create an `outputs.tf` file with the following structure:
```
output "instance_public_ip" {
  value = module.{module_name}.instance_public_ip
}
```
| Name                             | Description                                                                                                                                                                                                                                                 |
|----------------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| vpc_id                           | The id of the deployed vpc                                                                                                                                                                                                                                  |
| public_subnets_ids_list          | A list of the public subnets ids                                                                                                                                                                                                                            |
| private_subnets_ids_list         | A list of the private subnets ids                                                                                                                                                                                                                           |
| public_rout_table                | The public route table id                                                                                                                                                                                                                                   |
| internal_port                    | The internal Load Balancer should listen to this port                                                                                                                                                                                                       |
| management_name                  | The deployed Security Management AWS instance name                                                                                                                                                                                                          |
| load_balancer_url                | The URL of the external Load Balancer                                                                                                                                                                                                                       |
| external_load_balancer_arn       | The external Load Balancer ARN                                                                                                                                                                                                                              |
| internal_load_balancer_arn       | The internal Load Balancer ARN                                                                                                                                                                                                                              |
| external_lb_target_group_arn     | The external Load Balancer Target Group ARN                                                                                                                                                                                                                 |
| internal_lb_target_group_arn     | The internal Load Balancer Target Group ARN                                                                                                                                                                                                                 |
| autoscale_autoscaling_group_name | The name of the deployed AutoScaling Group                                                                                                                                                                                                                  |
| autoscale_autoscaling_group_arn  | The ARN for the deployed AutoScaling Group                                                                                                                                                                                                                  |
| autoscale_security_group_id      | The deployed AutoScaling Group's security group id                                                                                                                                                                                                          |
| autoscale_iam_role_name          | The deployed AutoScaling Group's IAM role name (if created)                                                                                                                                                                                                 |
| configuration_template           | The name that represents the configuration template. Configurations required to automatically provision the Gateways in the Auto Scaling Group, such as what Security Policy to install and which Blades to enable, will be placed under this template name |
| controller_name                  | The name that represents the controller. Configurations required to connect to your AWS environment, such as credentials and regions, will be placed under this controller name                                                                             |
