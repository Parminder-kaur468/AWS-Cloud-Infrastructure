# AWS Cloud Infrastructure — Step-by-Step Implementation

> The repository starter performs read-only AWS discovery and does not create cloud resources. The optional VPC lab below creates billable resources. Use a disposable account, check costs and permissions, and clean up after testing.

## Contents
1. Objective and architecture
2. Prerequisites
3. Install/configure CLI
4. Discover account and region
5. Plan network CIDRs
6. Optional VPC deployment
7. Security groups
8. Application and database tiers
9. Monitoring
10. Validation and cleanup

## 1. Objective and architecture
Design a multi-AZ environment with public ingress, private application subnets, isolated database subnets, load balancing, scaling, logging and backups. Build a small lab first; NAT gateways, load balancers and managed databases can incur ongoing charges.

## 2. Prerequisites
AWS account with MFA, least-privilege identity, AWS CLI v2, Git and jq. Select region, budget and approved IAM permissions. Never commit credentials, account IDs or Terraform state.

## 3. Install and configure CLI
Linux x86_64 example:
    
    curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o awscliv2.zip
    unzip awscliv2.zip
    sudo ./aws/install
    aws --version

Prefer IAM Identity Center:
    
    aws configure sso
    aws sso login

## 4. Discover account and region
    
    git clone https://github.com/Parminder-kaur468/AWS-Cloud-Infrastructure.git
    cd AWS-Cloud-Infrastructure
    bash examples/aws-cli-discovery.sh
    aws sts get-caller-identity
    aws configure list
    aws ec2 describe-regions --output table
    export AWS_REGION="ca-central-1"
    aws ec2 describe-availability-zones --region "$AWS_REGION" --output table

## 5. Plan network CIDRs
Example non-overlapping lab plan (verify against corporate/VPN networks):
- VPC 10.20.0.0/16
- Public 10.20.1.0/24 and 10.20.2.0/24
- App private 10.20.11.0/24 and 10.20.12.0/24
- DB isolated 10.20.21.0/24 and 10.20.22.0/24

## 6. Optional VPC deployment
This creates a VPC, two public subnets and an internet gateway; it is not the full production design. Run only in a disposable lab account:
    
    export AWS_REGION="ca-central-1"
    VPC_ID=$(aws ec2 create-vpc --cidr-block 10.20.0.0/16 --region "$AWS_REGION" --query 'Vpc.VpcId' --output text)
    aws ec2 create-tags --resources "$VPC_ID" --tags Key=Name,Value=portfolio-lab-vpc
    aws ec2 modify-vpc-attribute --vpc-id "$VPC_ID" --enable-dns-support
    aws ec2 modify-vpc-attribute --vpc-id "$VPC_ID" --enable-dns-hostnames
    AZ1=$(aws ec2 describe-availability-zones --region "$AWS_REGION" --query 'AvailabilityZones[0].ZoneName' --output text)
    AZ2=$(aws ec2 describe-availability-zones --region "$AWS_REGION" --query 'AvailabilityZones[1].ZoneName' --output text)
    PUB1=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block 10.20.1.0/24 --availability-zone "$AZ1" --query Subnet.SubnetId --output text)
    PUB2=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block 10.20.2.0/24 --availability-zone "$AZ2" --query Subnet.SubnetId --output text)
    IGW_ID=$(aws ec2 create-internet-gateway --query InternetGateway.InternetGatewayId --output text)
    aws ec2 attach-internet-gateway --vpc-id "$VPC_ID" --internet-gateway-id "$IGW_ID"
    RTB_ID=$(aws ec2 create-route-table --vpc-id "$VPC_ID" --query RouteTable.RouteTableId --output text)
    aws ec2 create-route --route-table-id "$RTB_ID" --destination-cidr-block 0.0.0.0/0 --gateway-id "$IGW_ID"
    aws ec2 associate-route-table --route-table-id "$RTB_ID" --subnet-id "$PUB1"
    aws ec2 associate-route-table --route-table-id "$RTB_ID" --subnet-id "$PUB2"
    aws ec2 modify-subnet-attribute --subnet-id "$PUB1" --map-public-ip-on-launch
    aws ec2 modify-subnet-attribute --subnet-id "$PUB2" --map-public-ip-on-launch
    printf 'VPC=%s\nSUBNET1=%s\nSUBNET2=%s\nIGW=%s\nRTB=%s\n' "$VPC_ID" "$PUB1" "$PUB2" "$IGW_ID" "$RTB_ID"

Keep resource IDs in private notes, not Git. Add private app/DB subnets and egress only after cost/routing review.

## 7. Security groups
Example HTTPS ingress from a trusted client CIDR; replace documentation-only address:
    
    CLIENT_CIDR="203.0.113.10/32"
    WEB_SG=$(aws ec2 create-security-group --group-name portfolio-web-sg --description "Lab web ingress" --vpc-id "$VPC_ID" --query GroupId --output text)
    aws ec2 authorize-security-group-ingress --group-id "$WEB_SG" --protocol tcp --port 443 --cidr "$CLIENT_CIDR"
    aws ec2 describe-security-groups --group-ids "$WEB_SG"

Never expose SSH/RDP or database ports to 0.0.0.0/0. Prefer Systems Manager, IAM roles, Secrets Manager and KMS.

## 8. Application and database tiers
For a complete architecture, create hardened launch templates in private subnets, Auto Scaling Groups and an Application Load Balancer with health checks. Select a current supported AMI rather than hardcoding an old AMI:
    
    aws ec2 describe-images --owners amazon --filters 'Name=name,Values=al2023-ami-*-x86_64' 'Name=state,Values=available' --region "$AWS_REGION" --query 'Images | sort_by(@,&CreationDate)[-5:].[ImageId,Name,CreationDate]' --output table

Use a private RDS subnet group across AZs, DB security group allowing only the app security group, encryption, TLS, backups and deletion protection. Store DB credentials in Secrets Manager. These managed services incur costs.

## 9. Monitoring
Enable CloudTrail, CloudWatch metrics/logs, VPC Flow Logs and alarms according to policy:
    
    aws cloudwatch describe-alarms --region "$AWS_REGION"
    aws ec2 describe-vpcs --region "$AWS_REGION" --output table
    aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" --region "$AWS_REGION" --output table

## 10. Validation and cleanup
Inspect route tables, subnet associations and security groups. For the disposable lab, delete dependencies in order: route table associations, custom route table, internet gateway attachment/gateway, security groups, subnets, then VPC. Example after confirming these IDs belong only to this lab:
    
    aws ec2 describe-route-tables --route-table-ids "$RTB_ID"
    aws ec2 delete-route-table --route-table-id "$RTB_ID"
    aws ec2 detach-internet-gateway --internet-gateway-id "$IGW_ID" --vpc-id "$VPC_ID"
    aws ec2 delete-internet-gateway --internet-gateway-id "$IGW_ID"
    aws ec2 delete-subnet --subnet-id "$PUB1"
    aws ec2 delete-subnet --subnet-id "$PUB2"
    aws ec2 delete-vpc --vpc-id "$VPC_ID"

Remove any additional resources created (NAT gateways, EIPs, EC2, load balancers, RDS and logs). Check billing after cleanup. If AWS reports dependencies, inspect them and remove only resources created for this lab.
