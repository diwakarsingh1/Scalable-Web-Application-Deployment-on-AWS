aws_region        = "ap-south-1"
project_name      = "aws-ec2-autoscaling"
environment       = "dev"
instance_type     = "t3.micro"
min_size          = 2
desired_capacity  = 2
max_size          = 5
cpu_target_value  = 50
