
# This tells Terraform to dynamically search AWS for the latest Amazon Linux 2023 image
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

#ASG for the web tier EC2 instances and targets the web facing ALB target group.

# Instance id is set to data.aws_instance.WebTierInstance.id because we want this application to be able to work globally instead of just in a single region. The data configuration means terraform will search for the correct region that my account is currently set to, rather than it being hardcoded in a single region and the AMI not working.

resource "aws_launch_template" "WebTierTemplate" {
  name_prefix   = "WebTier"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = "t2.micro"
  vpc_security_group_ids = [aws_security_group.WebTierSecurityGroup.id]
# base64encode is used to convert this bash script into a format that the AWS api can read and execute  on the insatnce. The AWS api can only understand a continuous string of chharacters and not the special characters we see here.
  user_data = base64encode(<<-EOF
                #!/bin/bash
    yum update -y
    yum install -y httpd
    systemctl start httpd
    systemctl enable httpd
    echo "<h1>Welcome to the Web Tier on Max's project :) (Internal)!</h1>" > /var/www/html/index.html
  EOF
  )
  lifecycle {
    create_before_destroy = true
  }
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
  target_group_arns         = [aws_lb_target_group.InternetFacingALBTargetGroup.arn]
  health_check_type         = "ELB"
  health_check_grace_period = 300
}





# ASG for the app tier of EC2 instances and targets the internal ALB target group.

resource "aws_launch_template" "AppTierTemplate" {
  name_prefix   = "AppTier"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = "t2.micro"
  vpc_security_group_ids = [aws_security_group.AppTierSecurityGroup.id]
  user_data = base64encode(<<-EOF
                #!/bin/bash
    yum update -y
    echo "<h1>Welcome to the App Tier on Max's project :) (Internal)!</h1>" > /var/www/html/index.html
  EOF
  )
  lifecycle {
    create_before_destroy = true
  }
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
