variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "db_name" {
  description = "PostgreSQL database name"
  type        = string
  default     = "myapp"
}

variable "db_username" {
  description = "PostgreSQL master username"
  type        = string
  default     = "dbadmin"
}

variable "alert_email" {
  description = "Email subscribed to the SNS alerts topic"
  type        = string
  default     = "khanfluent@outlook.com"
}
