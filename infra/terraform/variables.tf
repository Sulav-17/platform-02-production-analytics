variable "aws_region" {
  description = "AWS region for Project 2 infrastructure."
  type        = string
  default     = "ca-central-1"
}

variable "allowed_cidr" {
  description = "Single public IP allowed to connect to Redshift."
  type        = string
}

variable "namespace_name" {
  description = "Redshift Serverless namespace."
  type        = string
  default     = "platform-02-analytics"
}

variable "workgroup_name" {
  description = "Redshift Serverless workgroup."
  type        = string
  default     = "platform-02-analytics"
}

variable "database_name" {
  description = "Initial Redshift database."
  type        = string
  default     = "ontario_energy"
}
