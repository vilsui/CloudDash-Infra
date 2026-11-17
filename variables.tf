# variables.tf
variable "aws_region" {
  description = "AWS-alue (region), jonne resurssit luodaan"
  type        = string
  default     = "eu-north-1" # Tukholma on hyvä ja lähellä
}

variable "bucket_name" {
  description = "S3-ämpärin globaalisti uniikki nimi"
  type        = string
}