# outputs.tf
output "cloudfront_url" {
  description = "CloudFront-jakelun julkinen osoite"
  value       = aws_cloudfront_distribution.s3_distribution.domain_name
}

output "s3_bucket_name" {
  description = "Luodun S3-ämpärin nimi"
  value       = aws_s3_bucket.webapp_bucket.id
}
output "api_url" {
  description = "Backend API:n julkinen osoite"
  value       = aws_apigatewayv2_api.http_api.api_endpoint
}