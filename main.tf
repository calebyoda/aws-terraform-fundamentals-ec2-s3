terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# Specify and configure the AWS provider
provider "aws" {
  region = "us-east-1" # replace with your desired region
}

# EC2 instance, built via a reusable child module
module "ec2" {
  source        = "./modules/ec2"
  ami           = "ami-0b6d9d3d33ba97d99" # Ubuntu — verify current for your region before use
  instance_type = "t3.micro"
  name          = "terraform-demo-instance"
}

# S3 bucket
resource "aws_s3_bucket" "demo_bucket" {
  bucket = "your-unique-terraform-demo-bucket" # S3 bucket names are globally unique — choose your own

  tags = {
    Name        = "Terraform Demo Bucket"
    Environment = "Dev"
  }
}
