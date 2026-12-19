Fashion Corner – AWS CI/CD Infrastructure

Project Overview

Fashion Corner is a luxury fashion e-commerce frontend deployed on AWS using an automated CI/CD pipeline.

This repository contains the Infrastructure as Code (IaC) used to provision the AWS resources required for hosting the website and enabling secure deployments from GitHub Actions.

The infrastructure is managed using Terraform, while GitHub Actions automates the application build and deployment process.

Architecture

Deployment flow:

1. Developer pushes code to GitHub.
2. GitHub Actions triggers the CI/CD workflow.
3. The application is built using Node.js and Vite.
4. GitHub Actions authenticates with AWS using OpenID Connect (OIDC).
5. The generated website files are uploaded to a private Amazon S3 bucket.
6. Amazon CloudFront distributes the website over HTTPS.
7. CloudFront cache is invalidated to serve the latest deployment.

AWS Services Used

AWS Service| Purpose
Amazon S3| Private static website storage
Amazon CloudFront| Global content delivery over HTTPS
CloudFront Origin Access Control| Secure access from CloudFront to S3
AWS IAM| Role and permission management
IAM OIDC Identity Provider| Passwordless GitHub Actions authentication
AWS STS| Temporary credentials through role assumption

Infrastructure Provisioning

Terraform provisions and manages:

- Private S3 bucket with versioning and server-side encryption.
- CloudFront distribution with Origin Access Control.
- S3 bucket policy restricting access to the CloudFront distribution.
- GitHub Actions OIDC identity provider.
- IAM deployment role with restricted permissions.
- CloudFront invalidation permissions for automated deployments.

CI/CD Integration

The infrastructure supports automated deployment through GitHub Actions.

The deployment workflow performs:

- Source code checkout.
- Node.js setup.
- Dependency installation.
- Production build.
- AWS authentication using OIDC.
- Synchronization of build files to Amazon S3.
- CloudFront cache invalidation.

Security Practices

- No long-lived AWS access keys stored in GitHub.
- GitHub Actions uses OIDC for temporary AWS credentials.
- IAM trust policy restricts role assumption to the intended GitHub repository and main branch.
- S3 bucket is private.
- CloudFront accesses S3 through Origin Access Control.
- Terraform state and variable files are excluded from Git.

Repository Structure

fashion-corner-cicd-infra/
├── main.tf
├── variables.tf
├── outputs.tf
├── .gitignore
├── .terraform.lock.hcl
└── README.md

The exact file structure depends on the Terraform configuration.

Prerequisites

- AWS account
- AWS CLI
- Terraform
- Git
- GitHub repository
- Appropriate AWS permissions

Deployment Instructions

Initialize Terraform:

terraform init

Validate configuration:

terraform validate

Preview infrastructure changes:

terraform plan

Apply infrastructure changes only after reviewing the plan:

terraform apply

View infrastructure outputs:

terraform output

Cost Management

This project uses managed AWS services. CloudFront and S3 usage may incur charges.

Review AWS billing and usage regularly. When the infrastructure is no longer required, review resources and use Terraform destroy from the correct state directory to remove them.

Project Objective

The objective is to demonstrate practical AWS Cloud Engineering skills through Infrastructure as Code, secure identity federation, cloud storage, content delivery, and automated CI/CD deployment.

Technologies: AWS | Terraform | GitHub Actions | OIDC | Amazon S3 | CloudFront | IAM | Node.js | Vite