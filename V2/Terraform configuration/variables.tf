variable "vpc_cidr" {
  type        = string
  default     = "10.0.0.0/16"
  description = "CIDR block for the VPC"
}

variable "domain_name" {
  type        = string
  default     = "resta.uk"
  description = "The domain name for the SSL certificate"
}

variable "ssl_certificate_arn" {
  type        = string
  default     = "arn:aws:acm:us-east-1:148761635588:certificate/35e5ae7b-1ffb-4675-8c94-5583d4d6a43a"
  description = "The ARN of the SSL certificate from ACM"
}
