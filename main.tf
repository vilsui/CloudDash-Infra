# main.tf
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# AWS Providerin konfigurointi
provider "aws" {
  region = var.aws_region
}
# 1. Luodaan S3-ämpäri staattisille tiedostoille (React-sovellukselle)
resource "aws_s3_bucket" "webapp_bucket" {
  bucket = var.bucket_name

  # Tämä asetus sallii ämpärin poistamisen myöhemmin (esim. kurssin päätyttyä), 
  # vaikka sen sisällä olisi tiedostoja.
  force_destroy = true 

  tags = {
    Name    = "CloudDash Web Bucket"
    Project = "CloudDash"
  }
}

# 2. TIETOTURVA: Estetään kaikki suora julkinen pääsy ämpäriin netistä.
# (Vain CloudFront-jakelu saa myöhemmin oikeuden lukea näitä tiedostoja).
resource "aws_s3_bucket_public_access_block" "webapp_bucket_pab" {
  bucket = aws_s3_bucket.webapp_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}