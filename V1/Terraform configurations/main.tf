terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
  backend "s3" {
    bucket         = "max-threetierapp-terraform-state-2026" 
    key            = "3-tier-app/terraform.tfstate"        
    region         = "us-east-1"
    encrypt        = true 
  }
}

provider "aws" {
  region = "us-east-1"
}
