# Check Point CloudGuard Network Security Cross AZ Cluster for Transit Gateway Terraform module for AWS

Terraform module which deploys a Check Point CloudGuard Network Security Cross AZ Cluster into an existing VPC on AWS for Transit Gateway.

These types of Terraform resources are supported:
* [AWS Instance](https://www.terraform.io/docs/providers/aws/r/instance.html)
* [Security Group](https://www.terraform.io/docs/providers/aws/r/security_group.html)
* [Network interface](https://www.terraform.io/docs/providers/aws/r/network_interface.html)
* [IAM Role](https://www.terraform.io/docs/providers/aws/r/iam_role.html) - conditional creation

See the [Deploying Cross-AZ Cluster in AWS Transit Gateway (HA)](https://sc1.checkpoint.com/documents/IaaS/WebAdminGuides/EN/CP_CloudGuard_for_AWS_Cross_AZ_Cluster/Content/Topics-AWS-CrossAZ-Cluster-DG/Deployment-Steps-CrossAZ-Cluster-in-AWS-TGW-HA.htm) for additional information

This solution uses the following modules:
- amis
- cluster_iam_role

## Usage
Follow best practices for using CGNS modules on [the root page](https://registry.terraform.io/modules/checkpointsw/cloudguard-network-security/aws/latest#:~:text=Best%20Practices%20for%20Using%20Our%20Modules).


**Example:**
```
provider "aws" {}

module "example_module" {

    source  = "CheckPointSW/cloudguard-network-security/aws//modules/tgw_cross_az_cluster"
    version = "1.2.1"

    // --- VPC Network Configuration ---
    vpc_id = "vpc-1234"
    public_subnet_1 = "subnet-1234"
    public_subnet_2 = "subnet-2345"
    private_subnet_1 = "subnet-3456"
    private_subnet_2 = "subnet-4567"
    tgw_subnet_1_id = "subnet-5678"
    tgw_subnet_2_id = "subnet-6789"
    private_route_table = ""

    // --- EC2 Instance Configuration ---
    gateway_name = "Check-Point-Cluster-tf"
    gateway_instance_type = "c5.xlarge"
    key_name = "publickey"
    allocate_and_associate_eip = true
    volume_size = 200
    volume_encryption = "alias/aws/ebs"
    enable_instance_connect = false
    disable_instance_termination = false
    instance_tags = {
      key1 = "value1"
      key2 = "value2"
    }
    predefined_role = ""

    // --- Check Point Settings ---
    gateway_version = "R82.10-BYOL"
    admin_shell = "/etc/cli.sh"
    gateway_SICKey = "12345678"
    gateway_password_hash = ""
    gateway_maintenance_mode_password_hash = "" # For R81.10 and below the gateway_password_hash is used also as maintenance-mode password.

    // --- Quick connect to Smart-1 Cloud (Recommended) ---
    memberAToken = ""
    memberBToken = ""
  
    // --- Advanced Settings ---
    resources_tag_name = "tag-name"
    gateway_hostname = "gw-hostname"
    allow_upload_download = true
    enable_cloudwatch = false
    gateway_bootstrap_script = "echo 'this is bootstrap script' > /home/admin/bootstrap.txt"
    primary_ntp = ""
    secondary_ntp = ""
    existing_security_group_id = ""
}
 ```

- Conditional creation
  - To create an Elastic IP and associate it to each cluster member instance:
  ```
  allocate_and_associate_eip = "true"
  ```
  - To create IAM Role:
  ```
  predefined_role = ""
  ```
  - To create route from '0.0.0.0/0' to the Active Cluster member instance, please provide route table:
  ```
  private_route_table = "rtb-12345678"
  ```

  ### Optional re-deploy of cluster member:
  In case of re-deploying one cluster member, make sure that it's in STANDBY state, and the second member is the ACTIVE one.
  Follow the commands below in order to re-deploy (replace MEMBER with a or b):
  - terraform taint aws_instance.member-MEMBER-instance
  - terraform plan (review the changes)
  - terraform apply
  - In Smart Console: reset SIC with the re-deployed member and install policy

## Inputs

| Name                                      | Description                                                                                                                                                                        | Type        | Allowed Values                                                                                                                                                   |
|-------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|-------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------|
| vpc_id                                    | The VPC id in which to deploy                                                                                                                                                      | string      |                                                                                                                                                              |
| public_subnet_id                          | The public subnet of the cluster. The cluster's public IPs will be generated from this subnet                                                                                      | string      |                                                                                                                                                              |
| private_subnet_id                         | The private subnet of the cluster. The cluster's private IPs will be generated from this subnet                                                                                    | string      |                                                                                                                                                              |
| tgw_subnet_1_id                           | The TGW attachment subnet ID located in the 1st Availability Zone                                                                                                                  | string      |                                                                                                                                                              |
| tgw_subnet_2_id                           | The TGW attachment subnet ID located in the 2nd Availability Zone                                                                                                                  | string      |                                                                                                                                                              |
| private_route_table                       | (Optional) Set 0.0.0.0/0 route to the Active Cluster member instance in this route table                                                                                           | string      |                                                                                                                                                              |
| gateway_name                              | (Optional) The name tag of the Security Gateway instances                                                                                                                          | string      | **Default:** Check-Point-Cluster-tf                                                                             |
| gateway_instance_type                     | The instance type of the Security Gateways                                                                                                                                        | string      | - c5.large<br/>- c5.xlarge<br/>- c5.2xlarge<br/>- c5.4xlarge<br/>- c5.9xlarge<br/>- c5.12xlarge<br/>- c5.18xlarge<br/>- c5.24xlarge<br/>- c5n.large<br/>- c5n.xlarge<br/>- c5n.2xlarge<br/>- c5n.4xlarge<br/>- c5n.9xlarge<br/>- c5n.18xlarge<br/>- c5d.large<br/>- c5d.xlarge<br/>- c5d.2xlarge<br/>- c5d.4xlarge<br/>- c5d.9xlarge<br/>- c5d.12xlarge<br/>- c5d.18xlarge<br/>- c5d.24xlarge<br/>- m5.large<br/>- m5.xlarge<br/>- m5.2xlarge<br/>- m5.4xlarge<br/>- m5.8xlarge<br/>- m5.12xlarge<br/>- m5.16xlarge<br/>- m5.24xlarge<br/>- m6i.large<br/>- m6i.xlarge<br/>- m6i.2xlarge<br/>- m6i.4xlarge<br/>- m6i.8xlarge<br/>- m6i.12xlarge<br/>- m6i.16xlarge<br/>- m6i.24xlarge<br/>- m6i.32xlarge<br/>- c6i.large<br/>- c6i.xlarge<br/>- c6i.2xlarge<br/>- c6i.4xlarge<br/>- c6i.8xlarge<br/>- c6i.12xlarge<br/>- c6i.16xlarge<br/>- c6i.24xlarge<br/>- c6i.32xlarge<br/>- c6in.large<br/>- c6in.xlarge<br/>- c6in.2xlarge<br/>- c6in.4xlarge<br/>- c6in.8xlarge<br/>- c6in.12xlarge<br/>- c6in.16xlarge<br/>- c6in.24xlarge<br/>- c6in.32xlarge<br/>- r5.large<br/>- r5.xlarge<br/>- r5.2xlarge<br/>- r5.4xlarge<br/>- r5.8xlarge<br/>- r5.12xlarge<br/>- r5.16xlarge<br/>- r5.24xlarge<br/>- r5a.large<br/>- r5a.xlarge<br/>- r5a.2xlarge<br/>- r5a.4xlarge<br/>- r5a.8xlarge<br/>- r5a.12xlarge<br/>- r5a.16xlarge<br/>- r5a.24xlarge<br/>- r5b.large<br/>- r5b.xlarge<br/>- r5b.2xlarge<br/>- r5b.4xlarge<br/>- r5b.8xlarge<br/>- r5b.12xlarge<br/>- r5b.16xlarge<br/>- r5b.24xlarge<br/>- r5n.large<br/>- r5n.xlarge<br/>- r5n.2xlarge<br/>- r5n.4xlarge<br/>- r5n.8xlarge<br/>- r5n.12xlarge<br/>- r5n.16xlarge<br/>- r5n.24xlarge<br/>- r6i.large<br/>- r6i.xlarge<br/>- r6i.2xlarge<br/>- r6i.4xlarge<br/>- r6i.8xlarge<br/>- r6i.12xlarge<br/>- r6i.16xlarge<br/>- r6i.24xlarge<br/>- r6i.32xlarge<br/>- m6a.large<br/>- m6a.xlarge<br/>- m6a.2xlarge<br/>- m6a.4xlarge<br/>- m6a.8xlarge<br/>- m6a.12xlarge<br/>- m6a.16xlarge<br/>- m6a.24xlarge<br/>- m6a.32xlarge<br/>- m6a.48xlarge<br/>- r7a.xlarge<br/>- r7a.2xlarge<br/>- r7a.4xlarge<br/>- r7a.8xlarge<br/>- r7a.12xlarge<br/>- r7a.16xlarge<br/>- r7a.24xlarge<br/>- r7a.32xlarge<br/>- r7a.48xlarge<br/>- c7a.large<br/>- c7a.xlarge<br/>- c7a.2xlarge<br/>- c7a.4xlarge<br/>- c7a.8xlarge<br/>- c7a.12xlarge<br/>- c7a.16xlarge<br/>- c7a.24xlarge<br/>- c7a.32xlarge<br/>- c7a.48xlarge<br/>- c7a.metal-48xl<br/>- c8a.large<br/>- c8a.xlarge<br/>- c8a.2xlarge<br/>- c8a.4xlarge<br/>- c8a.8xlarge<br/>- c8a.12xlarge<br/>- c8a.16xlarge<br/>- c8a.24xlarge<br/>- c8a.48xlarge<br/>- c8a.metal-24xl<br/>- c8a.metal-48xl<br/>- c7i.large<br/>- c7i.xlarge<br/>- c7i.2xlarge<br/>- c7i.4xlarge<br/>- c7i.8xlarge<br/>- c7i.12xlarge<br/>- c7i.16xlarge<br/>- c7i.24xlarge<br/>- c7i.32xlarge<br/>- c7i.48xlarge<br/>- c7i.metal-24xl<br/>- c7i.metal-48xl<br/>- c7i-flex.large<br/>- c7i-flex.xlarge<br/>- c7i-flex.2xlarge<br/>- c7i-flex.4xlarge<br/>- c7i-flex.8xlarge<br/>- c7i-flex.12xlarge<br/>- c7i-flex.16xlarge<br/>- m7a.large<br/>- m7a.xlarge<br/>- m7a.2xlarge<br/>- m7a.4xlarge<br/>- m7a.8xlarge<br/>- m7a.12xlarge<br/>- m7a.16xlarge<br/>- m7a.24xlarge<br/>- m7a.32xlarge<br/>- m7a.48xlarge<br/>- m7i.large<br/>- m7i.xlarge<br/>- m7i.2xlarge<br/>- m7i.4xlarge<br/>- m7i.8xlarge<br/>- m7i.12xlarge<br/>- m7i.16xlarge<br/>- m7i.24xlarge<br/>- m7i.48xlarge<br/>- m7i.metal-24xl<br/>- m7i.metal-48xl<br/>- r7i.large<br/>- r7i.xlarge<br/>- r7i.2xlarge<br/>- r7i.4xlarge<br/>- r7i.8xlarge<br/>- r7i.12xlarge<br/>- r7i.16xlarge<br/>- r7i.24xlarge<br/>- r7i.48xlarge<br/>- r7i.metal-24xl<br/>- r7i.metal-48xl<br/>- r7iz.large<br/>- r7iz.xlarge<br/>- r7iz.2xlarge<br/>- r7iz.4xlarge<br/>- r7iz.8xlarge<br/>- r7iz.12xlarge<br/>- r7iz.16xlarge<br/>- r7iz.32xlarge<br/>- r7iz.metal-16xl<br/>- r7iz.metal-32xl<br/>- c8i.large<br/>- c8i.xlarge<br/>- c8i.2xlarge<br/>- c8i.4xlarge<br/>- c8i.8xlarge<br/>- c8i.12xlarge<br/>- c8i.16xlarge<br/>- c8i.24xlarge<br/>- c8i.32xlarge<br/>- c8i.48xlarge<br/>- c8i.96xlarge<br/>- c8i.metal-48xl<br/>- c8i.metal-96xl<br/>- c8in.large<br/>- c8in.xlarge<br/>- c8in.2xlarge<br/>- c8in.4xlarge<br/>- c8in.8xlarge<br/>- c8in.12xlarge<br/>- c8in.16xlarge<br/>- c8in.24xlarge<br/>- c8in.32xlarge<br/>- c8in.48xlarge<br/>- c8in.96xlarge<br/>- c8ine.large<br/>- c8ine.xlarge<br/>- c8ine.2xlarge<br/>- c8ine.4xlarge<br/>- c8ine.8xlarge<br/>- c8ine.12xlarge<br/>- m8ine.large<br/>- m8ine.xlarge<br/>- m8ine.2xlarge<br/>- m8ine.4xlarge<br/>- m8ine.8xlarge<br/>- m8ine.12xlarge<br/>- m8i-flex.large<br/>- m8i-flex.xlarge<br/>- m8i-flex.2xlarge<br/>- m8i-flex.4xlarge<br/>- m8i-flex.8xlarge<br/>- m8i-flex.12xlarge<br/>- m8i-flex.16xlarge<br/>- m8i.large<br/>- m8i.xlarge<br/>- m8i.2xlarge<br/>- m8i.4xlarge<br/>- m8i.8xlarge<br/>- m8i.12xlarge<br/>- m8i.16xlarge<br/>- m8i.24xlarge<br/>- m8i.32xlarge<br/>- m8i.48xlarge<br/>- m8i.96xlarge<br/>- m8i.metal-48xl<br/>- m8i.metal-96xl<br/>- r8i.large<br/>- r8i.xlarge<br/>- r8i.2xlarge<br/>- r8i.4xlarge<br/>- r8i.8xlarge<br/>- r8i.12xlarge<br/>- r8i.16xlarge<br/>- r8i.24xlarge<br/>- r8i.32xlarge<br/>- r8i.48xlarge<br/>- r8i.96xlarge<br/>- r8i.metal-48xl<br/>- r8i.metal-96xl<br/>- m8a.large<br/>- m8a.xlarge<br/>- m8a.2xlarge<br/>- m8a.4xlarge<br/>- m8a.8xlarge<br/>- m8a.12xlarge<br/>- m8a.16xlarge<br/>- m8a.24xlarge<br/>- m8a.48xlarge<br/>- r8a.xlarge<br/>- r8a.2xlarge<br/>- r8a.4xlarge<br/>- r8a.8xlarge<br/>- r8a.12xlarge<br/>- r8a.16xlarge<br/>- r8a.24xlarge<br/>- r8a.48xlarge<br/><br/>**Default:** c6in.xlarge |
| key_name                                  | The EC2 Key Pair name to allow SSH access to the instance                                                                                                                          | string      |                                                                                                                                                              |
| allocate_and_associate_eip                | If true, an elastic IP will be allocated and associated with each cluster member                                                                                                   | bool        | true/false<br>**Default:** true                                                                                        |
| volume_size                               | Root volume size (GB) - minimum 100                                                                                                                                                | number      | **Default:** 200                                                                                                 |
| volume_type                               | General Purpose SSD Volume Type                                                                                                                                                    | string      | - gp3<br>- gp2<br>**Default:** gp3                                                                                    |
| volume_encryption                         | KMS or CMK key Identifier. Use key ID, alias, or ARN.                                                                                                                              | string      | **Default:** alias/aws/ebs                                                                                      |
| enable_instance_connect                   | Enable AWS Instance Connect                                                                                                                 | bool        | true/false<br>**Default:** false                                                                                       |
| disable_instance_termination              | Prevents an instance from accidental termination                                                                                            | bool        | true/false<br>**Default:** false                                                                                       |
| metadata_imdsv2_required                  | Set true to deploy the instance with metadata v2 token required                                                                              | bool        | true/false<br>**Default:** true                                                                                        |
| instance_tags                             | (Optional) A map of tags as key=value pairs                                                                                                | map(string) | **Default:** {}                                                                                                 |
| predefined_role                           | (Optional) A predefined IAM role to attach to the cluster profile                                                                            | string      |                                                                                                                                                              |
| gateway_version                           | Gateway version and license                                                                                                                  | string      | - R81.20-BYOL<br>- R81.20-PAYG-NGTP<br>- R81.20-PAYG-NGTX<br>- R82-BYOL<br>- R82-PAYG-NGTP<br>- R82-PAYG-NGTX<br>- R82.10-BYOL<br>- R82.10-PAYG-NGTP<br>- R82.10-PAYG-NGTX<br>- R82.20-BYOL<br>- R82.20-PAYG-NGTP<br>- R82.20-PAYG-NGTX<br>**Default:** R82.10-BYOL                                            |
| admin_shell                               | Set the admin shell to enable advanced command line configuration                                                                            | string      | - /etc/cli.sh<br>- /bin/bash<br>- /bin/tcsh<br>**Default:** /etc/cli.sh                                                |
| gateway_SICKey                            | The Secure Internal Communication key for trusted connection between Check Point components.                                                | string      | **Default:** "12345678"                                                                                         |
| gateway_password_hash                     | (Optional) Admin user's password hash                                                                                                        | string      |                                                                                                                                                              |
| memberAToken                              | (Recommended) Quick connect to Smart-1 Cloud.                                                                                               | string      |                                                                                                                                                              |
| memberBToken                              | (Recommended) Quick connect to Smart-1 Cloud.                                                                                               | string      |                                                                                                                                                              |
| resources_tag_name                        | (Optional) Name tag prefix of the resources                                                                                                 | string      |                                                                                                                                                              |
| gateway_hostname                          | (Optional) The host name will be appended with member-a/b accordingly                                                                       | string      |                                                                                                                                                              |
| allow_upload_download                     | Automatically download Blade Contracts and other important data.                                                                            | bool        | true/false<br>**Default:** true                                                                                        |
| enable_cloudwatch                         | Report Check Point specific CloudWatch metrics                                                                                              | bool        | true/false<br>**Default:** false                                                                                       |
| gateway_bootstrap_script                  | (Optional) Semicolon-separated commands to run on the initial boot                                                                          | string      |                                                                                                                                                              |
| primary_ntp                               | (Optional) The IPv4 addresses of Network Time Protocol primary server                                                                        | string      | **Default:** 169.254.169.123                                                                                   |
| secondary_ntp                             | (Optional) The IPv4 addresses of Network Time Protocol secondary server                                                                      | string      | **Default:** 0.pool.ntp.org                                                                                    |
| gateway_maintenance_mode_password_hash    | (Optional) Admin user's maintenance-mode password hash                                                                                      | string      |                                                                                                                                                              |
| management_maintenance_mode_password_hash | (Optional) Management's maintenance-mode password hash                                                                                      | string      |                                                                                                                                                              |
 security_rules | List of security rules for ingress and egress.                                                         | list(object({<br/>    direction   = string    <br/>from_port   = any    <br/>to_port     = any <br/>protocol    = any <br/>cidr_blocks = list(any)<br/>}))         | **Default:** []|
| existing_security_group_id                | (Optional) The ID of an existing Security Group to use (e.g. sg-0123456789abcdef0). If empty, a new Security Group open to all traffic (0.0.0.0/0) will be created                 | string      | **Default:** ""                                                                                                                                                |



## Outputs
To display the outputs defined by the module, create an `outputs.tf` file with the following structure:
```
output "instance_public_ip" {
  value = module.{module_name}.instance_public_ip
}
```
| Name               | Description                       |
|--------------------|-----------------------------------|
| cluster_public_ip  | The public address of the cluster |
| member_a_public_ip | The public address of member A    |
| member_b_public_ip | The public address of member B    |
| member_a_ssh       | SSH command to member A           |
| member_b_ssh       | SSH command to member B           |
| member_a_url       | URL to the member A portal        |
| member_b_url       | URL to the member B portal        |
