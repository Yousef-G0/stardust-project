# 🔧 Project Stardust - Troubleshooting Guide

Common issues and their solutions for Project Stardust.

---

## 🚨 LocalStack Issues

### Problem: LocalStack won't start

**Symptoms:**
- `localstack start` fails
- Container doesn't appear in `docker ps`

**Solutions:**

1. **Check if Docker is running:**
```bash
docker ps
# If error, start Docker daemon
sudo systemctl start docker
```

2. **Check for port conflicts:**
```bash
# Check if port 4566 is in use
sudo lsof -i :4566
# Or
sudo netstat -tulpn | grep 4566

# Kill the process using the port
sudo kill -9 <PID>
```

3. **Remove old LocalStack containers:**
```bash
docker stop localstack_main
docker rm localstack_main
localstack start -d
```

4. **Check Docker resources:**
```bash
# Ensure Docker has enough resources
docker system df
docker system prune  # Clean up if needed
```

---

### Problem: LocalStack health check fails

**Symptoms:**
- `curl http://localhost:4566/_localstack/health` returns error
- Services show as "unavailable"

**Solutions:**

1. **Wait longer:**
```bash
# LocalStack needs time to initialize
sleep 15
curl http://localhost:4566/_localstack/health | jq
```

2. **Check LocalStack logs:**
```bash
docker logs localstack_main | tail -100
# Look for error messages
```

3. **Restart with fewer services:**
```bash
localstack stop
# Start only needed services
SERVICES=s3,dynamodb,lambda localstack start -d
```

4. **Check LocalStack version:**
```bash
localstack --version
# Update if needed
pip install --upgrade localstack
```

---

### Problem: "No such container: localstack_main"

**Solutions:**

1. **Check actual container name:**
```bash
docker ps -a | grep localstack
# Use the actual name shown
```

2. **Start with specific container name:**
```bash
docker run -d --name localstack_main \
  -p 4566:4566 \
  -e SERVICES=s3,dynamodb,lambda,apigateway,iam \
  localstack/localstack
```

---

## 🔧 Terraform Issues

### Problem: "terraform: command not found"

**Solutions:**

1. **Check if Terraform is installed:**
```bash
which terraform
# If nothing, install Terraform
```

2. **Add to PATH:**
```bash
export PATH=$PATH:/usr/local/bin
# Or add to ~/.bashrc
echo 'export PATH=$PATH:/usr/local/bin' >> ~/.bashrc
source ~/.bashrc
```

---

### Problem: "Error: Failed to get existing workspaces"

**Symptoms:**
- Terraform commands fail with workspace errors

**Solutions:**

1. **Remove .terraform directory:**
```bash
rm -rf .terraform .terraform.lock.hcl
terraform init
```

2. **Check file permissions:**
```bash
chmod -R 755 .
```

---

### Problem: "Error acquiring the state lock"

**Solutions:**

1. **Force unlock (use with caution):**
```bash
terraform force-unlock <LOCK_ID>
```

2. **Check for other Terraform processes:**
```bash
ps aux | grep terraform
kill -9 <PID>
```

---

### Problem: "Provider registry.terraform.io/hashicorp/aws not available"

**Solutions:**

1. **Reinitialize Terraform:**
```bash
rm -rf .terraform .terraform.lock.hcl
terraform init
```

2. **Check internet connection:**
```bash
ping registry.terraform.io
```

3. **Use specific provider version:**
```hcl
# In providers.tf
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "= 5.31.0"  # Pin specific version
    }
  }
}
```

---

### Problem: "Error creating S3 bucket: BucketAlreadyOwnedByYou"

**Solutions:**

1. **Destroy and recreate:**
```bash
terraform destroy -target=aws_s3_bucket.images
terraform apply
```

2. **Manually delete from LocalStack:**
```bash
aws --endpoint-url=http://localhost:4566 s3 rb s3://stardust-images-bucket --force
terraform apply
```

---

### Problem: Resources already exist errors

**Solutions:**

1. **Import existing resources:**
```bash
# Example for S3 bucket
terraform import aws_s3_bucket.images stardust-images-bucket
```

2. **Destroy and recreate:**
```bash
terraform destroy
terraform apply
```

3. **Check LocalStack state:**
```bash
# List all S3 buckets
aws --endpoint-url=http://localhost:4566 s3 ls

# List all DynamoDB tables
aws --endpoint-url=http://localhost:4566 dynamodb list-tables
```

---

## 🐍 Lambda Issues

### Problem: Lambda function not triggering on S3 upload

**Symptoms:**
- Upload image to S3
- No DynamoDB entry created

**Debugging steps:**

1. **Check S3 notification configuration:**
```bash
aws --endpoint-url=http://localhost:4566 s3api get-bucket-notification-configuration \
  --bucket stardust-images-bucket
```

Expected output should show Lambda configuration.

2. **Check Lambda logs:**
```bash
docker logs localstack_main | grep "stardust-s3-trigger"
```

3. **Manually invoke Lambda:**
```bash
# Test with sample S3 event
cat > test-event.json << 'EOF'
{
  "Records": [
    {
      "s3": {
        "bucket": {
          "name": "stardust-images-bucket"
        },
        "object": {
          "key": "test.jpg"
        }
      }
    }
  ]
}
EOF

aws --endpoint-url=http://localhost:4566 lambda invoke \
  --function-name stardust-s3-trigger \
  --payload file://test-event.json \
  output.json

cat output.json
```

4. **Check Lambda permissions:**
```bash
aws --endpoint-url=http://localhost:4566 lambda get-policy \
  --function-name stardust-s3-trigger
```

**Solutions:**

1. **Recreate S3 notification:**
```bash
terraform destroy -target=aws_s3_bucket_notification.bucket_notification
terraform apply
```

2. **Wait longer after upload:**
```bash
# Lambda may need time to process
sleep 10
```

3. **Check file extension:**
```bash
# Lambda only triggers for .jpg and .png
# Make sure your file has the right extension
```

---

### Problem: Lambda returns "ModuleNotFoundError: No module named 'boto3'"

**Solutions:**

1. **For LocalStack, boto3 is pre-installed**
   - This shouldn't happen in LocalStack
   - Check Lambda runtime version

2. **If packaging for real AWS:**
```bash
cd lambda_code/s3_trigger
pip install boto3 -t .
zip -r ../s3_trigger.zip .
cd ../..
```

---

### Problem: Lambda timeout errors

**Solutions:**

1. **Increase timeout in main.tf:**
```hcl
resource "aws_lambda_function" "s3_trigger" {
  # ...
  timeout = 60  # Increase from 30 to 60 seconds
}
```

2. **Apply changes:**
```bash
terraform apply
```

---

## 🌐 API Gateway Issues

### Problem: API returns 404 Not Found

**Solutions:**

1. **Check API URL:**
```bash
terraform output api_url
# Use the exact URL shown
```

2. **Check route configuration:**
```bash
aws --endpoint-url=http://localhost:4566 apigatewayv2 get-apis
aws --endpoint-url=http://localhost:4566 apigatewayv2 get-routes --api-id <API_ID>
```

3. **Recreate API:**
```bash
terraform destroy -target=aws_apigatewayv2_api.main
terraform apply
```

---

### Problem: API returns 500 Internal Server Error

**Solutions:**

1. **Test Lambda directly:**
```bash
aws --endpoint-url=http://localhost:4566 lambda invoke \
  --function-name stardust-api-handler \
  --payload '{}' \
  output.json

cat output.json
```

2. **Check Lambda logs:**
```bash
docker logs localstack_main | grep "stardust-api-handler"
```

3. **Check DynamoDB has data:**
```bash
aws --endpoint-url=http://localhost:4566 dynamodb scan \
  --table-name stardust-images-metadata
```

---

### Problem: API returns empty response

**Solutions:**

1. **Check if Lambda has DynamoDB permissions:**
```bash
# Verify IAM policy
terraform show | grep -A 20 "aws_iam_policy"
```

2. **Ensure data exists:**
```bash
# Upload test image
echo "test" > test.jpg
aws --endpoint-url=http://localhost:4566 s3 cp test.jpg s3://stardust-images-bucket/
sleep 10

# Check DynamoDB
aws --endpoint-url=http://localhost:4566 dynamodb scan --table-name stardust-images-metadata
```

---

## 📊 DynamoDB Issues

### Problem: "ResourceNotFoundException" when scanning table

**Solutions:**

1. **Check table exists:**
```bash
aws --endpoint-url=http://localhost:4566 dynamodb list-tables
```

2. **Recreate table:**
```bash
terraform destroy -target=aws_dynamodb_table.images_metadata
terraform apply
```

---

### Problem: Items not appearing in DynamoDB

**Solutions:**

1. **Check Lambda was invoked:**
```bash
docker logs localstack_main | grep "stardust-s3-trigger"
```

2. **Manually put item to test:**
```bash
aws --endpoint-url=http://localhost:4566 dynamodb put-item \
  --table-name stardust-images-metadata \
  --item '{
    "ImageID": {"S": "test.jpg"},
    "Title": {"S": "Test"},
    "Description": {"S": "Test Description"},
    "S3URL": {"S": "s3://bucket/test.jpg"},
    "Timestamp": {"N": "1234567890"}
  }'

# Verify
aws --endpoint-url=http://localhost:4566 dynamodb scan --table-name stardust-images-metadata
```

---

## ☁️ AWS CLI Issues

### Problem: "Unable to locate credentials"

**Solutions:**

1. **Create AWS credentials:**
```bash
mkdir -p ~/.aws
cat > ~/.aws/credentials << EOF
[default]
aws_access_key_id = test
aws_secret_access_key = test
EOF
```

2. **Use environment variables:**
```bash
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
```

---

### Problem: Commands timeout or hang

**Solutions:**

1. **Check LocalStack is running:**
```bash
curl http://localhost:4566/_localstack/health
```

2. **Use shorter timeout:**
```bash
aws --endpoint-url=http://localhost:4566 \
    --cli-connect-timeout 5 \
    s3 ls
```

---

## 🐳 Docker Issues

### Problem: "Permission denied" when running Docker commands

**Solutions:**

1. **Add user to docker group:**
```bash
sudo usermod -aG docker $USER
newgrp docker
# Or log out and back in
```

2. **Use sudo (not recommended long-term):**
```bash
sudo docker ps
```

---

### Problem: Docker daemon not running

**Solutions:**

1. **Start Docker:**
```bash
sudo systemctl start docker
sudo systemctl enable docker  # Start on boot
```

2. **Check Docker status:**
```bash
sudo systemctl status docker
```

---

## 🔍 General Debugging Steps

### Check Everything is Working

Run this comprehensive check:

```bash
#!/bin/bash
echo "=== Checking Prerequisites ==="
command -v docker && echo "✓ Docker installed" || echo "✗ Docker missing"
command -v terraform && echo "✓ Terraform installed" || echo "✗ Terraform missing"
command -v aws && echo "✓ AWS CLI installed" || echo "✗ AWS CLI missing"
command -v localstack && echo "✓ LocalStack installed" || echo "✗ LocalStack missing"

echo -e "\n=== Checking Docker ==="
docker ps && echo "✓ Docker running" || echo "✗ Docker not running"

echo -e "\n=== Checking LocalStack ==="
curl -s http://localhost:4566/_localstack/health > /dev/null && echo "✓ LocalStack healthy" || echo "✗ LocalStack not responding"

echo -e "\n=== Checking Terraform ==="
[ -d .terraform ] && echo "✓ Terraform initialized" || echo "✗ Terraform not initialized"

echo -e "\n=== Checking Infrastructure ==="
terraform state list && echo "✓ Resources exist" || echo "✗ No resources"

echo -e "\n=== Checking AWS Resources ==="
aws --endpoint-url=http://localhost:4566 s3 ls && echo "✓ Can list S3" || echo "✗ S3 not working"
aws --endpoint-url=http://localhost:4566 dynamodb list-tables && echo "✓ Can list DynamoDB" || echo "✗ DynamoDB not working"
aws --endpoint-url=http://localhost:4566 lambda list-functions && echo "✓ Can list Lambda" || echo "✗ Lambda not working"
```

---

## 🆘 Still Having Issues?

### Clean Slate Approach

When all else fails, start fresh:

```bash
# 1. Destroy everything
terraform destroy -auto-approve 2>/dev/null
localstack stop 2>/dev/null
docker stop localstack_main 2>/dev/null
docker rm localstack_main 2>/dev/null

# 2. Clean up Terraform
rm -rf .terraform .terraform.lock.hcl terraform.tfstate* *.zip

# 3. Clean up Docker
docker system prune -f

# 4. Start fresh
SERVICES=s3,dynamodb,lambda,apigateway,iam localstack start -d
sleep 15

# 5. Deploy
terraform init
terraform apply -auto-approve

# 6. Test
./test.sh
```

---

## 📞 Getting Help

1. **Check LocalStack Logs:**
   ```bash
   docker logs localstack_main | tail -100
   ```

2. **Enable Terraform Debug:**
   ```bash
   export TF_LOG=DEBUG
   terraform apply
   ```

3. **Check GitHub Issues:**
   - LocalStack: https://github.com/localstack/localstack/issues
   - Terraform AWS Provider: https://github.com/hashicorp/terraform-provider-aws/issues

4. **Community Support:**
   - LocalStack Slack: https://localstack.cloud/slack
   - Terraform Forum: https://discuss.hashicorp.com/

---

Remember: Most issues can be solved by restarting LocalStack and re-deploying! 🔄
