# Project Stardust - Serverless Image Catalog System

[![Terraform](https://img.shields.io/badge/Terraform-1.7+-purple?logo=terraform)](https://www.terraform.io/)
[![LocalStack](https://img.shields.io/badge/LocalStack-3.0+-blue?logo=localstack)](https://localstack.cloud/)
[![Python](https://img.shields.io/badge/Python-3.11-green?logo=python)](https://www.python.org/)
[![AWS](https://img.shields.io/badge/AWS-Services-orange?logo=amazon-aws)](https://aws.amazon.com/)

A serverless, event-driven image cataloging system built with **Terraform** and **LocalStack** for local AWS development. This project simulates a production-ready "Picture-of-the-Day" service architecture.

## Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Features](#features)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Project Structure](#project-structure)
- [Usage](#usage)
- [Testing](#testing)

## Overview

Project Stardust is a DevOps training exercise that demonstrates:
- Infrastructure as Code (IaC) with Terraform
- Event-driven serverless architecture
- Local AWS development with LocalStack
- AWS best practices and security patterns
- Automated deployment workflows

The system automatically catalogs uploaded images and provides a REST API to retrieve the latest image metadata.

## 🏗️ Architecture

```
┌──────────────┐
│   S3 Bucket  │
│  (Images)    │
└──────┬───────┘
       │ Upload Event
       ▼
┌──────────────────┐
│ Lambda Function  │
│  (S3 Trigger)    │
└──────┬───────────┘
       │ Write Metadata
       ▼
┌──────────────────┐      ┌──────────────────┐
│ DynamoDB Table   │◄─────┤ Lambda Function  │
│  (Metadata)      │ Read │  (API Handler)   │
└──────────────────┘      └────────▲─────────┘
                                   │
                                   │ Invoke
                          ┌────────┴─────────┐
                          │  API Gateway     │
                          │  GET /latest-    │
                          │     picture      │
                          └──────────────────┘
```

### Components

| Component | Purpose | Technology |
|-----------|---------|------------|
| **S3 Bucket** | Store uploaded images | Amazon S3 |
| **DynamoDB Table** | Store image metadata | Amazon DynamoDB |
| **S3 Trigger Lambda** | Process upload events | AWS Lambda (Python) |
| **API Handler Lambda** | Serve API requests | AWS Lambda (Python) |
| **API Gateway** | REST API endpoint | Amazon API Gateway |
| **IAM Role & Policy** | Secure access control | AWS IAM |

##  Features

-  **Automated Metadata Extraction**: Automatically catalogs images on upload
-  **RESTful API**: Simple GET endpoint to retrieve latest image info
-  **Event-Driven**: Uses S3 events to trigger processing
-  **Infrastructure as Code**: Complete Terraform implementation
-  **Local Development**: Fully functional on LocalStack
-  **Security First**: Implements least privilege IAM policies
-  **Production-Ready**: Follows AWS best practices
-  **Well-Documented**: Comprehensive comments and documentation

## Prerequisites

Before you begin, ensure you have the following installed:

### Required Software

- **Docker Desktop** (v20.10+)
  ```bash
  docker --version
  ```

- **Python 3** (v3.8+)
  ```bash
  python3 --version
  ```

- **Terraform** (v1.0+)
  ```bash
  terraform --version
  ```

- **AWS CLI** (v2.0+)
  ```bash
  aws --version
  ```

- **LocalStack** (v3.0+)
  ```bash
  pip install localstack
  localstack --version
  ```

### System Requirements

- Operating System: Linux (Ubuntu/Kali), macOS, or Windows with WSL2
- RAM: Minimum 4GB available
- Disk Space: 2GB free space

## Quick Start

### 1. Clone the Repository

```bash
git clone https://github.com/Yousef-G0/stardust-project.git
cd stardust-project
```

### 2. Set Up Python Virtual Environment

```bash
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
pip install localstack boto3
```

### 3. Start LocalStack

```bash
SERVICES=s3,dynamodb,lambda,apigateway,iam localstack start -d
```

Wait 10-15 seconds for LocalStack to fully start.

### 4. Deploy Infrastructure

```bash
terraform init
terraform plan
terraform apply
```

Type `yes` when prompted.

### 5. Test the System

```bash
# Get outputs
BUCKET=$(terraform output -raw bucket_name)
API_URL=$(terraform output -raw api_url)

# Upload test image
echo "Test image" > test.jpg
aws --endpoint-url=http://localhost:4566 s3 cp test.jpg s3://$BUCKET/test.jpg

# Call API
curl "${API_URL}/latest-picture" | jq
```

## Project Structure

```
stardust-project/
├── main.tf                    # Main infrastructure resources
├── variables.tf               # Input variables
├── outputs.tf                 # Output values
├── providers.tf               # Provider configuration
├── README.md                  # This file
├── .gitignore                 # Git ignore rules
├── lambda_code/
│   ├── s3_trigger/
│   │   └── main.py           # S3 event handler
│   └── api_handler/
│       └── main.py           # API request handler
└── venv/                      # Python virtual environment
```

## Usage

### Upload Images

```bash
# Upload a single image
aws --endpoint-url=http://localhost:4566 s3 cp image.jpg s3://stardust-images-bucket/image.jpg

# Upload multiple images
aws --endpoint-url=http://localhost:4566 s3 sync ./images/ s3://stardust-images-bucket/
```

### Query API

```bash
# Get latest picture metadata
curl "$(terraform output -raw api_url)/latest-picture"

# Pretty print with jq
curl "$(terraform output -raw api_url)/latest-picture" | jq
```

### Check DynamoDB

```bash
# Scan all items
aws --endpoint-url=http://localhost:4566 dynamodb scan \
  --table-name stardust-images-metadata

# Get specific item
aws --endpoint-url=http://localhost:4566 dynamodb get-item \
  --table-name stardust-images-metadata \
  --key '{"ImageID": {"S": "image.jpg"}}'
```

### View Lambda Logs

```bash
# View LocalStack logs
docker logs localstack_main | grep lambda
```

## Testing

```bash

# Get infrastructure outputs
BUCKET=$(terraform output -raw bucket_name)
TABLE=$(terraform output -raw table_name)
API_URL=$(terraform output -raw api_url)

echo " Bucket: $BUCKET"
echo " Table: $TABLE"
echo " API: $API_URL"

# Test 1: Upload image
echo "Test image content" > test-image-1.jpg
aws --endpoint-url=http://localhost:4566 s3 cp test-image-1.jpg s3://$BUCKET/



# Test 2: Check DynamoDB
aws --endpoint-url=http://localhost:4566 dynamodb scan --table-name $TABLE

# Test 3: Call API
curl "${API_URL}/latest-picture" | jq


```

##  Resources

- [Terraform AWS Provider Docs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [LocalStack Documentation](https://docs.localstack.cloud/)
- [AWS Lambda Python Guide](https://docs.aws.amazon.com/lambda/latest/dg/lambda-python.html)
- [AWS API Gateway Documentation](https://docs.aws.amazon.com/apigateway/)


##  Acknowledgments

- Galaxy Gazers Inc. for the project concept
- LocalStack team for the amazing local AWS emulation
- HashiCorp for Terraform
- AWS for comprehensive documentation

---




