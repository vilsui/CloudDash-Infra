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

# 3. Luodaan CloudFront Origin Access Control (OAC)
# Tämä on nykyaikainen ja turvallinen tapa antaa CloudFrontille luku-oikeus S3-ämpäriin
resource "aws_cloudfront_origin_access_control" "default" {
  name                              = "CloudDash OAC"
  description                       = "OAC for CloudDash static site"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# 4. Luodaan CloudFront-jakelu
resource "aws_cloudfront_distribution" "s3_distribution" {
  origin {
    domain_name              = aws_s3_bucket.webapp_bucket.bucket_regional_domain_name
    origin_id                = aws_s3_bucket.webapp_bucket.id
    origin_access_control_id = aws_cloudfront_origin_access_control.default.id
  }

  enabled             = true
  is_ipv6_enabled     = true
  default_root_object = "index.html" # Sivu, joka ladataan oletuksena

  default_cache_behavior {
    allowed_methods  = ["GET", "HEAD"]
    cached_methods   = ["GET", "HEAD"]
    target_origin_id = aws_s3_bucket.webapp_bucket.id

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }

    viewer_protocol_policy = "redirect-to-https"
    min_ttl                = 0
    default_ttl            = 3600
    max_ttl                = 86400
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }

  tags = {
    Project = "CloudDash"
  }
}
# 5. S3-ämpärin oikeuksien määrittely (Bucket Policy)
# Sallitaan vain tämän projektin CloudFront-jakelun lukea tiedostoja.
data "aws_iam_policy_document" "s3_bucket_policy" {
  statement {
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.webapp_bucket.arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.s3_distribution.arn]
    }
  }
}

resource "aws_s3_bucket_policy" "webapp_bucket_policy" {
  bucket = aws_s3_bucket.webapp_bucket.id
  policy = data.aws_iam_policy_document.s3_bucket_policy.json
}