
# This tells Terraform to dynamically search AWS for the latest Amazon Linux 2023 image
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

#ASG for the web tier EC2 instances and targets the web facing ALB target group.

# Instance id is set to data.aws_instance.WebTierInstance.id because we want this application to be able to work globally instead of just in a single region. The data configuration means terraform will search for the correct region that my account is currently set to, rather than it being hardcoded in a single region and the AMI not working.

resource "aws_launch_template" "WebTierTemplate" {
  name_prefix   = "WebTier"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = "t2.micro"
  vpc_security_group_ids = [aws_security_group.WebTierSecurityGroup.id]
  key_name = "three-tier-key"
  iam_instance_profile {
    name = aws_iam_instance_profile.EC2InstanceProfile.name
  }

metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "optional" 
    http_put_response_hop_limit = 1
  }

# base64encode is used to convert this bash script into a format that the AWS api can read and execute  on the instance. The AWS api can only understand a continuous string of characters and not the special characters we see here.

# This replacement for the user_data block uses Terraform's templatefile function to read the bash script from the external web_tier.sh file. This allows us to keep our application scripts logically separated from our infrastructure code, making both much easier to manage. During the terraform apply phase, Terraform reads the file and dynamically injects the generated Internal ALB DNS name into the script's placeholders. This fully rendered script is then passed to the AWS Launch Template, ensuring that when the EC2 instances eventually boot and execute the script, they already possess the correct, hardcoded routing information needed to act as a reverse proxy
# Reads the bash script and dynamically injects the RDS credentials
# Reads the bash script and dynamically injects the Internal ALB DNS
  user_data = base64encode(templatefile("${path.module}/web_tier.sh", {
    internal_alb_dns = aws_lb.InternalALB.dns_name
  }))
}

resource "aws_autoscaling_group" "WebTierASG" {
  name                      = "WebTierASG"
  max_size                  = 3
  min_size                  = 2
  desired_capacity          = 2
  launch_template {
    id      = aws_launch_template.WebTierTemplate.id
    version = "$Latest"
  }
  vpc_zone_identifier       = [aws_subnet.PublicSubnet1-WebTier.id, aws_subnet.PublicSubnet2-WebTier.id]
  target_group_arns = [aws_lb_target_group.InternetFacingALBTargetGroup.arn]
  health_check_type         = "ELB"
  health_check_grace_period = 300
}





# ASG for the app tier of EC2 instances and targets the internal ALB target group.

resource "aws_launch_template" "AppTierTemplate" {
  name_prefix   = "AppTier"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = "t2.micro"
  vpc_security_group_ids = [aws_security_group.AppTierSecurityGroup.id]
  key_name = "three-tier-key"
  iam_instance_profile {
    name = aws_iam_instance_profile.EC2InstanceProfile.name
  }
metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "optional" 
    http_put_response_hop_limit = 1
  }

# This replacement for the user data block is used to read the bash script from the app_tier.sh file and inject the RDS credentials into the script before it is executed on the EC2 instances. The templatefile function allows us to read the contents of the app_tier.sh file and replace the placeholders with the actual values from the RDS instance. This way, we can keep our bash script separate from our Terraform code and easily manage it as a separate file. The placeholders in the app_tier.sh file will be replaced with the actual values from the RDS instance when the script is executed on the EC2 instances.

# Reads the bash script and dynamically injects the RDS credentials
  user_data = base64encode(templatefile("${path.module}/app_tier.sh", {
    # split() removes the ":3306" port from the endpoint string
    db_endpoint = split(":", aws_db_instance.DatabaseInstance.endpoint)[0]
    db_user     = aws_db_instance.DatabaseInstance.username
    db_pass     = aws_db_instance.DatabaseInstance.password
    db_name     = aws_db_instance.DatabaseInstance.db_name
  }))
}



resource "aws_autoscaling_group" "AppTierASG" {
  name                      = "AppTierASG"
  max_size                  = 3
  min_size                  = 2
  desired_capacity          = 2
  launch_template {
    id      = aws_launch_template.AppTierTemplate.id
    version = "$Latest"
  }
  vpc_zone_identifier       = [aws_subnet.PrivateSubnet1-AppTier.id, aws_subnet.PrivateSubnet2-AppTier.id]
  target_group_arns         = [aws_lb_target_group.InternalALBTargetGroup.arn]
  health_check_type         = "ELB"
  health_check_grace_period = 300
}
