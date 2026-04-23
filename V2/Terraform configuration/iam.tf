# Here we have created the IAM role and instance profile for the EC2 instances to allow them to communicate with AWS Systems Manager (SSM).
resource "aws_iam_role" "EC2SSMRole" {
  name = "EC2SSMRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      },
    ]
  })
}

# We are attatching the managed policy "AmazonSSMManagedInstanceCore" to the IAM role we just created. This policy grants the necessary permissions for the EC2 instances to communicate with SSM and perform actions such as sending logs, executing commands, and more.
resource "aws_iam_role_policy_attachment" "SSMManagedInstanceCore" {
  role       = aws_iam_role.EC2SSMRole.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# The IAM instance profile is what EC2 instances will actually attach to to enable the SSM functionality and permissions. The role lives within the policy, which is now being attached to a usable EC2 instance profile.
resource "aws_iam_instance_profile" "EC2InstanceProfile" {
  name = "EC2InstanceProfile"
  role = aws_iam_role.EC2SSMRole.name
}
