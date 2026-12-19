# ==========================================
# FASHION CORNER - AWS CI/CD INFRASTRUCTURE
# ==========================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "ap-southeast-2"
}

# ==========================================
# VARIABLES
# ==========================================

variable "github_owner" {
  description = "Your GitHub username or organization"
  type        = string
}

variable "github_repository" {
  description = "GitHub repository name"
  type        = string
  default     = "fashion-corner-web"
}

# ==========================================
# DATA SOURCES
# ==========================================

data "aws_caller_identity" "current" {}

# ==========================================
# 1. S3 WEBSITE BUCKET
# ==========================================

resource "aws_s3_bucket" "website" {
  bucket_prefix = "fashion-corner-web-"

  tags = {
    Name        = "Fashion Corner Website"
    Environment = "Production"
    Project     = "Fashion Corner CI-CD"
  }
}

# ==========================================
# 2. S3 SECURITY
# ==========================================

resource "aws_s3_bucket_public_access_block" "website" {
  bucket = aws_s3_bucket.website.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "website" {
  bucket = aws_s3_bucket.website.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "website" {
  bucket = aws_s3_bucket.website.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "website" {
  bucket = aws_s3_bucket.website.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# ==========================================
# 3. CLOUDFRONT ORIGIN ACCESS CONTROL
# ==========================================

resource "aws_cloudfront_origin_access_control" "website" {
  name                              = "fashion-corner-oac"
  description                       = "Secure access from CloudFront to S3"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# ==========================================
# 4. CLOUDFRONT DISTRIBUTION
# ==========================================

resource "aws_cloudfront_distribution" "website" {
  enabled             = true
  comment             = "Fashion Corner Website Distribution"
  default_root_object = "index.html"
  price_class         = "PriceClass_100"

  origin {
    domain_name              = aws_s3_bucket.website.bucket_regional_domain_name
    origin_id                = "fashion-corner-s3-origin"
    origin_access_control_id = aws_cloudfront_origin_access_control.website.id

    s3_origin_config {
      origin_access_identity = ""
    }
  }

  default_cache_behavior {
    target_origin_id       = "fashion-corner-s3-origin"
    viewer_protocol_policy = "redirect-to-https"

    allowed_methods = [
      "GET",
      "HEAD",
      "OPTIONS"
    ]

    cached_methods = [
      "GET",
      "HEAD"
    ]

    compress = true

    forwarded_values {
      query_string = false

      cookies {
        forward = "none"
      }
    }
  }

  # React Router SPA support

  custom_error_response {
    error_code         = 403
    response_code      = 200
    response_page_path = "/index.html"
  }

  custom_error_response {
    error_code         = 404
    response_code      = 200
    response_page_path = "/index.html"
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
    Name    = "Fashion Corner CloudFront"
    Project = "Fashion Corner CI-CD"
  }
}

# ==========================================
# 5. S3 BUCKET POLICY
# Allow CloudFront to read website files
# ==========================================

resource "aws_s3_bucket_policy" "website" {
  bucket = aws_s3_bucket.website.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AllowCloudFrontReadOnly"
        Effect = "Allow"

        Principal = {
          Service = "cloudfront.amazonaws.com"
        }

        Action = [
          "s3:GetObject"
        ]

        Resource = "${aws_s3_bucket.website.arn}/*"

        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.website.arn
          }
        }
      }
    ]
  })
}

# ==========================================
# 6. GITHUB OIDC PROVIDER
# ==========================================

resource "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"

  client_id_list = [
    "sts.amazonaws.com"
  ]

  tags = {
    Name    = "GitHub Actions OIDC"
    Project = "Fashion Corner CI-CD"
  }
}

# ==========================================
# 7. IAM DEPLOYMENT ROLE
# ==========================================

resource "aws_iam_role" "github_deploy" {
  name = "fashion-corner-github-deploy-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Federated = aws_iam_openid_connect_provider.github.arn
        }

        Action = "sts:AssumeRoleWithWebIdentity"

        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"

            "token.actions.githubusercontent.com:sub" = "repo:${var.github_owner}/${var.github_repository}:ref:refs/heads/main"
          }
        }
      }
    ]
  })

  tags = {
    Name    = "Fashion Corner GitHub Deployment Role"
    Project = "Fashion Corner CI-CD"
  }
}

# ==========================================
# 8. IAM DEPLOYMENT PERMISSIONS
# ==========================================

resource "aws_iam_role_policy" "github_deploy" {
  name = "fashion-corner-deployment-permissions"
  role = aws_iam_role.github_deploy.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "S3BucketAccess"
        Effect = "Allow"

        Action = [
          "s3:ListBucket"
        ]

        Resource = aws_s3_bucket.website.arn
      },
      {
        Sid    = "S3ObjectDeployment"
        Effect = "Allow"

        Action = [
          "s3:PutObject",
          "s3:DeleteObject"
        ]

        Resource = "${aws_s3_bucket.website.arn}/*"
      },
      {
        Sid    = "CloudFrontInvalidation"
        Effect = "Allow"

        Action = [
          "cloudfront:CreateInvalidation"
        ]

        Resource = aws_cloudfront_distribution.website.arn
      }
    ]
  })
}

# ==========================================
# 9. OUTPUTS
# ==========================================

output "s3_bucket_name" {
  description = "Website S3 bucket name"
  value       = aws_s3_bucket.website.bucket
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID"
  value       = aws_cloudfront_distribution.website.id
}

output "cloudfront_website_url" {
  description = "Fashion Corner website URL"
  value       = "https://${aws_cloudfront_distribution.website.domain_name}"
}

output "github_deployment_role_arn" {
  description = "IAM role for GitHub Actions"
  value       = aws_iam_role.github_deploy.arn
}