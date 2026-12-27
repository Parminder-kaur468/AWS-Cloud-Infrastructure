# Detailed Step-by-Step Procedure: AWS Cloud Infrastructure

> The repository includes architecture documentation and read-only AWS discovery. The optional network lab creates billable resources. Use a disposable account, MFA, a budget alert and least-privilege permissions. Never deploy this lab into production.

## 1. Understand the target architecture
Design a VPC across two Availability Zones, public ingress subnets, private application subnets, isolated database subnets, controlled egress, IAM roles, load balancing, monitoring and backups. NAT gateways, load balancers and RDS have ongoing costs.

## 2. Install tools and authenticate
    
    git --version
    aws --version
    jq --version

Clone:
    
    git clone https://github.com/Parminder-kaur468/AWS-Cloud-Infrastructure.git
    cd AWS-Cloud-Infrastructure
    find . -maxdepth 3 -type f -print | sort
    bash examples/aws-cli-discovery.sh

Prefer IAM Identity Center:
    
    aws configure sso
    aws sso login
    aws sts get-caller-identity

Select region and inspect AZs:
    
    export AWS_REGION="ca-central-1"
    aws configure set region "$AWS_REGION"
    aws ec2 describe-availability-zones --region "$AWS_REGION" --output table

## 3. Plan non-overlapping CIDRs
    
    export PROJECT="portfolio-lab"
    export VPC_CIDR="10.20.0.0/16"
    export PUB1_CIDR="10.20.1.0/24"
    export PUB2_CIDR="10.20.2.0/24"
    export APP1_CIDR="10.20.11.0/24"
    export APP2_CIDR="10.20.12.0/24"
    export DB1_CIDR="10.20.21.0/24"
    export DB2_CIDR="10.20.22.0/24"

Confirm these ranges do not overlap home, office, VPN or peered networks.

## 4. Create VPC and subnets (billable)
    
    VPC_ID=$(aws ec2 create-vpc --cidr-block "$VPC_CIDR" --tag-specifications "ResourceType=vpc,Tags=[{Key=Name,Value=$PROJECT-vpc}]" --query Vpc.VpcId --output text)
    aws ec2 modify-vpc-attribute --vpc-id "$VPC_ID" --enable-dns-support
    aws ec2 modify-vpc-attribute --vpc-id "$VPC_ID" --enable-dns-hostnames
    AZ1=$(aws ec2 describe-availability-zones --query 'AvailabilityZones[0].ZoneName' --output text)
    AZ2=$(aws ec2 describe-availability-zones --query 'AvailabilityZones[1].ZoneName' --output text)
    PUB1=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block "$PUB1_CIDR" --availability-zone "$AZ1" --query Subnet.SubnetId --output text)
    PUB2=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block "$PUB2_CIDR" --availability-zone "$AZ2" --query Subnet.SubnetId --output text)
    APP1=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block "$APP1_CIDR" --availability-zone "$AZ1" --query Subnet.SubnetId --output text)
    APP2=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block "$APP2_CIDR" --availability-zone "$AZ2" --query Subnet.SubnetId --output text)
    DB1=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block "$DB1_CIDR" --availability-zone "$AZ1" --query Subnet.SubnetId --output text)
    DB2=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block "$DB2_CIDR" --availability-zone "$AZ2" --query Subnet.SubnetId --output text)

Tag resources and store IDs privately:
    
    aws ec2 create-tags --resources "$PUB1" "$PUB2" "$APP1" "$APP2" "$DB1" "$DB2" --tags Key=Project,Value="$PROJECT"

## 5. Configure public routing
    
    IGW_ID=$(aws ec2 create-internet-gateway --query InternetGateway.InternetGatewayId --output text)
    aws ec2 attach-internet-gateway --vpc-id "$VPC_ID" --internet-gateway-id "$IGW_ID"
    RTB_PUBLIC=$(aws ec2 create-route-table --vpc-id "$VPC_ID" --query RouteTable.RouteTableId --output text)
    aws ec2 create-route --route-table-id "$RTB_PUBLIC" --destination-cidr-block 0.0.0.0/0 --gateway-id "$IGW_ID"
    aws ec2 associate-route-table --route-table-id "$RTB_PUBLIC" --subnet-id "$PUB1"
    aws ec2 associate-route-table --route-table-id "$RTB_PUBLIC" --subnet-id "$PUB2"
    aws ec2 modify-subnet-attribute --subnet-id "$PUB1" --map-public-ip-on-launch
    aws ec2 modify-subnet-attribute --subnet-id "$PUB2" --map-public-ip-on-launch

Keep app/database subnets without direct internet routes. Add NAT or VPC endpoints only after cost and security review.

## 6. Create a restricted web security group
Replace the source with your trusted public IP /32:
    
    TRUSTED_CIDR="REPLACE_WITH_TRUSTED_IP/32"
    WEB_SG=$(aws ec2 create-security-group --group-name "$PROJECT-web" --description "Portfolio lab HTTPS ingress" --vpc-id "$VPC_ID" --query GroupId --output text)
    aws ec2 authorize-security-group-ingress --group-id "$WEB_SG" --protocol tcp --port 443 --cidr "$TRUSTED_CIDR"
    aws ec2 describe-security-groups --group-ids "$WEB_SG"

For a full three-tier design, use separate ALB, application and DB security groups. Allow app traffic only from ALB and DB traffic only from app. Never expose SSH/RDP/database ports publicly.

## 7. Add application and database layers
Use a current supported AMI, IAM instance profile and private application subnets behind an Application Load Balancer. Configure health checks and Auto Scaling across AZs. For RDS, use a DB subnet group across AZs, encryption, TLS, backups, deletion protection and Secrets Manager. These resources are optional and billable; check current pricing.

## 8. Verify networking
    
    aws ec2 describe-vpcs --vpc-ids "$VPC_ID" --output table
    aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" --output table
    aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$VPC_ID" --output table
    aws ec2 describe-security-groups --filters "Name=vpc-id,Values=$VPC_ID" --output table

Enable CloudTrail, CloudWatch and VPC Flow Logs according to account policy.

## 9. Clean up
Delete any EC2, load balancer, Auto Scaling, RDS, NAT gateway and EIP resources created before deleting the VPC. Then:
    
    aws ec2 describe-network-interfaces --filters "Name=vpc-id,Values=$VPC_ID"
    aws ec2 delete-route-table --route-table-id "$RTB_PUBLIC"
    aws ec2 detach-internet-gateway --internet-gateway-id "$IGW_ID" --vpc-id "$VPC_ID"
    aws ec2 delete-internet-gateway --internet-gateway-id "$IGW_ID"
    for S in "$PUB1" "$PUB2" "$APP1" "$APP2" "$DB1" "$DB2"; do aws ec2 delete-subnet --subnet-id "$S"; done
    aws ec2 delete-vpc --vpc-id "$VPC_ID"

Remove only lab resources. If AWS reports dependencies, inspect them first. Confirm billing after cleanup.
