# Application load balancer to distrubute traffic from the Internet Gateway to the web servers in the public subnets. It is set to be internet-facing and is associated with the security group that allows HTTP and HTTPS traffic.
resource "aws_lb" "InternetFacingALB" {
  name               = "InternetFacingALB"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.ALBSecurityGroupPublic.id]
  subnets            = [aws_subnet.PublicSubnet1-WebTier.id, aws_subnet.PublicSubnet2-WebTier.id]

  tags = {
    Name = "ThreeTierWebApp-ALB"
  }
}


# The job of ALB listeners is to listen for incoming traffic on a specific port and protocol, and then forward that traffic to the appropriate target group based on the rules defined in the listener. If forwarding HTTPS traffic, the ALB listener holds the cert and performs the decryption compute to send the traffic internally as HTTP.

# The default action for this listener has been set to forward. This is because it is the job of the listener to send the traffic to its destination, rather than having a 'fixed response'.

resource "aws_lb_listener" "InternetFacingALBListenerHTTP" {
  load_balancer_arn = aws_lb.InternetFacingALB.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.InternetFacingALBTargetGroup.arn
  }
}



# This is the HTTPS listener for the Internet facing ALB. It is currently disabled becasue it requires an SSL cert to be assocaited with the ALB in order to use port 443 and secure HTTPS. To make this functional, I need to go to AWS ACM and create a public SSL certificate for the domain that I want to use for this ALB, and then associate that certificate with the ALB. Once that is done, I can enable this listener to allow HTTPS traffic to the ALB. 

/* resource "aws_lb_listener" "InternetFacingALBListenerHTTPS" {
  load_balancer_arn = aws_lb.InternetFacingALB.arn
  port              = "443"
  protocol          = "HTTPS"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.InternetFacingALBTargetGroup.arn
  }
}
*/

# The job of an ALB Target Group is to act as an intelligent list of IP addresses and ports that the ALB can forward traffic to. In this case, the EC2 instances in the web tier. Target groups also perform health checks on these EC2 instances and sends a '200 OK' if the instances are healthy.

resource "aws_lb_target_group" "InternetFacingALBTargetGroup" {
  name     = "TargetGroupWebTier"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.ThreeTierWebApp.id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name = "TargetGroupWebTier"
  }
}















# Application Load Balancer to distribute traffic from the web tier EC2 instances to the app tier EC2 instances. Only accepts HTTP traffic as it is not internet facing and is associated with the security group that allows HTTP traffic from the web tier security group.

resource "aws_lb" "InternalALB" {
  name               = "InternalALB"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [aws_security_group.InternalALBSecurityGroup.id]
  subnets            = [aws_subnet.PrivateSubnet1-AppTier.id, aws_subnet.PrivateSubnet2-AppTier.id]

  tags = {
    Name = "InternalALB"
  }
}

resource "aws_lb_listener" "InternalALBListenerHTTP" {
  load_balancer_arn = aws_lb.InternalALB.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.InternalALBTargetGroup.arn
  }
}

resource "aws_lb_target_group" "InternalALBTargetGroup" {
  name     = "TargetGroupAppTier"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.ThreeTierWebApp.id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name = "TargetGroupAppTier"
  }
}
 

