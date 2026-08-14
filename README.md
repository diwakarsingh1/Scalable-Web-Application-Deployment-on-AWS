# AWS EC2 Auto Scaling Web Application

A hands-on AWS project demonstrating a highly available and dynamically scalable web application using:

- Amazon EC2
- EC2 Launch Template
- Application Load Balancer (ALB)
- Target Group
- Auto Scaling Group (ASG)
- CloudWatch target-tracking scaling
- Security Groups
- Terraform
- Nginx

The project uses the **AWS default VPC and default subnets**. It does not create a custom VPC, NAT Gateway, or custom routing infrastructure.

## Architecture

```text
                         Internet
                            |
                            v
                +------------------------+
                | Application Load       |
                | Balancer (ALB)         |
                | HTTP : 80              |
                +-----------+------------+
                            |
                            v
                +------------------------+
                | Target Group           |
                | HTTP : 80              |
                | Protocol: HTTP/1.1      |
                +-----------+------------+
                            |
              +-------------+-------------+
              |             |             |
              v             v             v
          EC2 Node 1    EC2 Node 2    EC2 Node N
              ^             ^             ^
              |             |             |
              +-------------+-------------+
                            |
                +-----------+------------+
                | Auto Scaling Group      |
                | Min: 2                  |
                | Desired: 2              |
                | Max: 5                  |
                +-----------+------------+
                            |
                            v
                CloudWatch Target Tracking
                       CPU Target: 50%
```

## Project Goals

This project demonstrates:

1. Launching EC2 instances automatically from a Launch Template.
2. Serving a simple Nginx web page from each EC2 instance.
3. Distributing traffic through an Application Load Balancer.
4. Registering EC2 instances automatically in a Target Group.
5. Scaling out when average EC2 CPU utilization increases.
6. Scaling in when workload decreases.
7. Maintaining a minimum of 2 EC2 instances.
8. Limiting the fleet to a maximum of 5 EC2 instances.
9. Replacing instances when the Auto Scaling Group loses capacity.
10. Keeping application instances accessible through the ALB rather than directly from the internet.

## AWS Resources

| Resource | Configuration |
|---|---|
| VPC | AWS default VPC |
| Subnets | AWS default subnets |
| Load Balancer | Application Load Balancer |
| Listener | HTTP :80 |
| Target Group | Instance targets, HTTP :80 |
| Target Group Protocol Version | HTTP/1.1 |
| Launch Template | Amazon Linux 2023 |
| Instance Type | `t3.micro` by default |
| Auto Scaling Group | Min 2 / Desired 2 / Max 5 |
| Scaling Policy | Target Tracking |
| CPU Target | 50% |
| Web Server | Nginx |
| Stickiness | Disabled |
| EC2 Public IP | Enabled for the simple default-VPC lab |
| SSH | Not opened by the application security group |

> **Cost warning:** This project creates billable AWS resources. In particular, Application Load Balancers and EC2 instances can incur charges. Destroy the infrastructure when you are finished testing.

## Repository Structure

```text
aws-ec2-autoscaling-project/
├── .github/
│   └── workflows/
│       └── terraform-check.yml
├── .gitignore
├── README.md
├── main.tf
├── variables.tf
├── outputs.tf
├── versions.tf
├── user-data.sh.tftpl
└── scripts/
    └── load-test.sh
```

## Prerequisites

Install/configure:

- AWS account
- AWS CLI
- Terraform
- Git

Configure AWS credentials:

```bash
aws configure
```

Verify the selected account:

```bash
aws sts get-caller-identity
```

Set the AWS region:

```bash
export AWS_REGION=ap-south-1
```

The default region in this project is `ap-south-1` (Mumbai). You can change it through Terraform variables.

## Important Default VPC Requirement

This project intentionally uses the AWS **default VPC**.

Before running Terraform, make sure the selected region has:

- A default VPC
- At least two default subnets in different Availability Zones

Check:

```bash
aws ec2 describe-vpcs \
  --filters Name=isDefault,Values=true \
  --region ap-south-1
```

Check default subnets:

```bash
aws ec2 describe-subnets \
  --filters Name=defaultForAz,Values=true \
  --region ap-south-1
```

If your region does not have a default VPC, create/restore the default VPC from the AWS VPC console before running this project.

## Deploy

### 1. Clone the repository

```bash
git clone https://github.com/<YOUR_USERNAME>/aws-ec2-autoscaling-project.git
cd aws-ec2-autoscaling-project
```

### 2. Initialize Terraform

```bash
terraform init
```

### 3. Format Terraform

```bash
terraform fmt -recursive
```

### 4. Review the plan

```bash
terraform plan
```

### 5. Deploy

```bash
terraform apply
```

Type:

```text
yes
```

Terraform will create:

```text
Security Groups
       |
       +---- ALB Security Group
       |
       +---- EC2 Security Group

Target Group
       |
       v
Application Load Balancer
       |
       v
Launch Template
       |
       v
Auto Scaling Group
       |
       +---- EC2
       +---- EC2
```

## Get the Application URL

After deployment:

```bash
terraform output -raw alb_dns_name
```

Open the returned URL in a browser:

```text
http://<ALB-DNS-NAME>
```

You should see a page similar to:

```text
AWS EC2 Auto Scaling Demo

Instance ID: i-xxxxxxxxxxxxxxxxx
Availability Zone: ap-south-1a
Private IP: 172.31.x.x
Hostname: ip-172-31-x-x
```

Refresh the page several times. The ALB may route requests to different instances.

## Auto Scaling Configuration

The default configuration is:

```text
Minimum capacity = 2
Desired capacity = 2
Maximum capacity = 5
CPU target       = 50%
```

### Scale Out

When average CPU utilization remains above the target, the Auto Scaling Group can launch additional EC2 instances:

```text
2 instances
    |
    | CPU increases
    v
3 instances
    |
    v
4 instances
    |
    v
5 instances
```

The ASG will never intentionally exceed the configured maximum of 5 instances.

### Scale In

When workload decreases, the ASG can terminate instances:

```text
5 instances
    |
    | CPU decreases
    v
4 instances
    |
    v
3 instances
    |
    v
2 instances
```

It will maintain at least 2 instances.

## How Load Balancing Works

The request path is:

```text
Browser
   |
   v
Application Load Balancer
   |
   v
HTTP :80 Listener
   |
   v
Target Group
   |
   +---- EC2-1
   |
   +---- EC2-2
   |
   +---- EC2-3
   |
   +---- EC2-4
   |
   +---- EC2-5
```

The Target Group performs HTTP health checks against `/`.

Only healthy targets receive traffic.

## Health Check

The application exposes:

```text
GET /
```

The Target Group health check uses:

```text
Protocol: HTTP
Port: traffic-port
Path: /
```

The Nginx service is installed and started automatically through EC2 User Data.

## Security Groups

Two security groups are created.

### ALB Security Group

Inbound:

```text
HTTP :80
Source: 0.0.0.0/0
```

Outbound:

```text
All traffic
```

### EC2 Security Group

Inbound:

```text
HTTP :80
Source: ALB Security Group
```

Outbound:

```text
All traffic
```

Port 22 is intentionally not opened by this project.

## Load Testing

The repository includes:

```text
scripts/load-test.sh
```

The script uses `ab` (ApacheBench).

Install ApacheBench on Ubuntu:

```bash
sudo apt update
sudo apt install -y apache2-utils
```

Run:

```bash
./scripts/load-test.sh http://<ALB-DNS-NAME>
```

Or manually:

```bash
ab -n 100000 -c 100 http://<ALB-DNS-NAME>/
```

For a longer test:

```bash
ab -n 500000 -c 200 http://<ALB-DNS-NAME>/
```

> Load testing can generate significant traffic and AWS charges. Use reasonable values for a learning environment.

## Demonstration Plan

### Test 1 — Initial Capacity

Verify:

```text
ASG Desired Capacity: 2
ASG In-Service: 2
```

Check:

```text
EC2 → Auto Scaling Groups → aws-ec2-demo-asg
```

### Test 2 — Target Group

Go to:

```text
EC2 → Target Groups → aws-ec2-demo-tg
```

Expected:

```text
EC2-1 → Healthy
EC2-2 → Healthy
```

### Test 3 — ALB

Open:

```text
http://<ALB-DNS-NAME>
```

Verify that Nginx responds.

### Test 4 — Scale Out

Start the load test:

```bash
./scripts/load-test.sh http://<ALB-DNS-NAME>
```

Monitor:

```text
CloudWatch
EC2 CPU Utilization
Auto Scaling Activity
Target Group Healthy Targets
```

Expected behavior:

```text
CPU increases
     |
     v
CloudWatch metric
     |
     v
Target Tracking Policy
     |
     v
ASG launches more EC2 instances
     |
     v
Instances register in Target Group
     |
     v
ALB starts routing traffic to them
```

The ASG may take several minutes to react. Scaling is not instantaneous.

### Test 5 — Scale In

Stop the load test.

Wait for CPU utilization to remain low long enough for the scaling policy to react.

Expected:

```text
5 → 4 → 3 → 2
```

The exact number and timing of scaling events depend on AWS Auto Scaling evaluation and cooldown behavior.

### Test 6 — Self-Healing

Terminate one ASG-managed EC2 instance from the EC2 console.

Expected:

```text
EC2 instance terminated
        |
        v
ASG detects reduced capacity
        |
        v
Replacement EC2 launched
        |
        v
Nginx installed by User Data
        |
        v
Instance registers with Target Group
        |
        v
Target becomes Healthy
```

## Useful AWS CLI Commands

### List instances

```bash
aws ec2 describe-instances \
  --filters "Name=tag:Project,Values=aws-ec2-autoscaling"
```

### Check Auto Scaling Group

```bash
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names aws-ec2-demo-asg
```

### Check Target Group health

```bash
aws elbv2 describe-target-health \
  --target-group-arn "$(terraform output -raw target_group_arn)"
```

### Check ALB

```bash
aws elbv2 describe-load-balancers \
  --names aws-ec2-demo-alb
```

## Terraform Outputs

After deployment:

```bash
terraform output
```

Important outputs:

```text
alb_dns_name
application_url
autoscaling_group_name
target_group_arn
launch_template_id
```

## Destroy the Infrastructure

When finished:

```bash
terraform destroy
```

Type:

```text
yes
```

Verify in the AWS Console that the ALB, EC2 instances, Target Group, Launch Template, and Security Groups are no longer needed.

## GitHub Push

Create a new empty GitHub repository named:

```text
aws-ec2-autoscaling-project
```

Then:

```bash
git init
git add .
git commit -m "Initial AWS EC2 Auto Scaling project"
git branch -M main
git remote add origin https://github.com/<YOUR_USERNAME>/aws-ec2-autoscaling-project.git
git push -u origin main
```

## Recommended Git Workflow

```bash
git status
git add .
git commit -m "Update infrastructure"
git push
```

## CI/CD

The repository includes a GitHub Actions workflow that runs:

```text
terraform fmt -check
terraform init
terraform validate
```

The workflow does **not** run `terraform apply`.

AWS credentials are therefore not required for the validation workflow.

For production deployments, use GitHub OIDC with an AWS IAM role instead of storing long-lived AWS access keys in GitHub Secrets.

## Project Learning Outcomes

After completing this project, you should be able to explain:

- What an EC2 instance is.
- What an EC2 Launch Template is.
- What an Auto Scaling Group does.
- Difference between minimum, desired, and maximum capacity.
- What a Target Group does.
- How ALB listener rules work.
- How ALB health checks work.
- How an ALB distributes requests.
- How CloudWatch metrics drive Auto Scaling.
- Difference between scale-out and scale-in.
- How Auto Scaling provides self-healing.
- Why EC2 instances should not be directly exposed when an ALB is used.
- How Security Groups control traffic between ALB and EC2.
- How Terraform provisions the complete infrastructure.

## Future Enhancements

After completing this version, the project can be extended with:

- HTTPS using ACM
- Route 53 custom domain
- Custom VPC
- Public/private subnet architecture
- NAT Gateway
- AWS Systems Manager Session Manager
- CloudWatch Dashboard
- CloudWatch alarms
- ALB request-count-based scaling
- Terraform modules
- GitHub Actions Terraform plan/apply
- S3 remote Terraform state
- DynamoDB state locking
- Application deployment from GitHub
- Dockerized application
- ECS migration
- Blue/green deployment

## Cleanup

Always destroy the lab when you no longer need it:

```bash
terraform destroy
```

---

## License

This project is provided for learning and demonstration purposes.
# Scalable-Web-Application-Deployment-on-AWS
