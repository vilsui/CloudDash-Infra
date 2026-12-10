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
  default_root_object = "app.html" # Sivu, joka ladataan oletuksena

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
# 6. Ladataan testisivu S3-ämpäriin
resource "aws_s3_object" "index_html" {
  bucket       = aws_s3_bucket.webapp_bucket.id
  key          = "app.html"
  content      = replace(file("index.html"), "__API_URL__", aws_apigatewayv2_api.http_api.api_endpoint)
  content_type = "text/html"
  etag         = md5(replace(file("index.html"), "__API_URL__", aws_apigatewayv2_api.http_api.api_endpoint))
}

# --- BACKEND KERROS ---

# 1. IAM-rooli Lambdalle (Kuka saa suorittaa koodia)
data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda_role" {
  name               = "clouddash_lambda_role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}

# 2. Turvakäytäntö: Annetaan oikeus vain kirjoittaa lokeja CloudWatchiin (Least Privilege)
resource "aws_iam_role_policy_attachment" "lambda_logs" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# 3. Pakataan backend-kansion koodi automaattisesti zip-tiedostoksi
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/backend"
  output_path = "${path.module}/backend.zip"
}

# 4. Itse Lambda-funktio
resource "aws_lambda_function" "api_backend" {
  filename         = data.archive_file.lambda_zip.output_path
  function_name    = "CloudDash-API"
  role             = aws_iam_role.lambda_role.arn
  handler          = "index.handler"
  runtime          = "nodejs20.x"
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  tags = {
    Project = "CloudDash"
  }
}
# 5. API Gateway (HTTP API) - "Ulko-ovi" internetistä Lambdaan
resource "aws_apigatewayv2_api" "http_api" {
  name          = "CloudDash-API"
  protocol_type = "HTTP"

  # CORS-asetukset (Sallii S3/CloudFront-sivustomme hakea täältä dataa)
 cors_configuration {
  allow_origins = ["*"]
  allow_methods = ["GET", "POST", "OPTIONS"]
  allow_headers = ["*"]
  }
}

# 6. API Gatewayn integraatio Lambdaan
resource "aws_apigatewayv2_integration" "lambda_integration" {
  api_id           = aws_apigatewayv2_api.http_api.id
  integration_type = "AWS_PROXY"
  integration_uri  = aws_lambda_function.api_backend.invoke_arn
}

# 7. Reititys: kaikki saapuvat pyynnöt ohjataan tälle integraatiolle
resource "aws_apigatewayv2_route" "default_route" {
  api_id    = aws_apigatewayv2_api.http_api.id
  route_key = "$default"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

# Stage (Vakio, ottaa muutokset automaattisesti käyttöön)
resource "aws_apigatewayv2_stage" "default_stage" {
  api_id      = aws_apigatewayv2_api.http_api.id
  name        = "$default"
  auto_deploy = true
}

# 8. Lupa: Annetaan API Gatewaylle turvallisuusoikeus herättää Lambda
resource "aws_lambda_permission" "api_gw" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.api_backend.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.http_api.execution_arn}/*/*"
}

# --- DATAKERROS (Tietokanta) ---

# 1. Luodaan DynamoDB-tietokanta
resource "aws_dynamodb_table" "visitor_table" {
  name         = "CloudDash-Visitors"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }
}

# 2. Annetaan Lambdalle oikeus lukea ja kirjoittaa tietokantaan
data "aws_iam_policy_document" "lambda_dynamodb" {
  statement {
    actions = [
      "dynamodb:PutItem",
      "dynamodb:GetItem",
      "dynamodb:UpdateItem"
    ]
    resources = [aws_dynamodb_table.visitor_table.arn]
  }
}

resource "aws_iam_role_policy" "lambda_dynamodb_policy" {
  name   = "lambda_dynamodb_policy"
  role   = aws_iam_role.lambda_role.id
  policy = data.aws_iam_policy_document.lambda_dynamodb.json
}