provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "platform-02-production-analytics"
      ManagedBy   = "Terraform"
      Environment = "development"
    }
  }
}
