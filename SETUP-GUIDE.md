# SETUP GUIDE - Laulain Web Application on AWS EKS

## Prerequisites Checklist

Before you begin, ensure you have:

### AWS Resources
- [ ] VPC ID
- [ ] Private Subnet IDs (at least 2, preferably 3 in different AZs)
- [ ] Public Subnet IDs (at least 2, preferably 3 in different AZs)
- [ ] VPC CIDR block
- [ ] Ubuntu server with Docker, Jenkins, Maven, Git, kubectl installed
- [ ] Private IP of Jenkins server
- [ ] Route53 hosted zone (domain name)
- [ ] AWS CLI configured on your local machine

### Local Tools
- [ ] Terraform 1.6+
- [ ] kubectl
- [ ] AWS CLI configured
- [ ] Git
- [ ] Text editor

## Step-by-Step Setup

### Step 1: Gather AWS Information

Run these commands to gather the required information:

```bash
# Get VPC information
aws ec2 describe-vpcs --query 'Vpcs[*].[VpcId,CidrBlock,Tags[?Key==`Name`].Value|[0]]' --output table

# Get private subnets
aws ec2 describe-subnets \
  --filters "Name=vpc-id,Values=<YOUR_VPC_ID>" "Name=tag:Tier,Values=Private" \
  --query 'Subnets[*].[SubnetId,AvailabilityZone,CidrBlock]' --output table

# Get public subnets
aws ec2 describe-subnets \
  --filters "Name=vpc-id,Values=<YOUR_VPC_ID>" "Name=tag:Tier,Values=Public" \
  --query 'Subnets[*].[SubnetId,AvailabilityZone,CidrBlock]' --output table

# Get Route53 hosted zones
aws route53 list-hosted-zones --query 'HostedZones[*].[Name,Id]' --output table

# Get your Jenkins server private IP
aws ec2 describe-instances \
  --filters "Name=tag:Name,Values=*jenkins*" \
  --query 'Reservations[*].Instances[*].[InstanceId,PrivateIpAddress,Tags[?Key==`Name`].Value|[0]]' \
  --output table
```

### Step 2: Clone and Configure Project

```bash
# Clone the project
git clone <your-repo-url>
cd java-web-app-project

# Navigate to terraform directory
cd terraform

# Copy the example tfvars file
cp terraform.tfvars.example terraform.tfvars
```

### Step 3: Edit terraform.tfvars

Open `terraform.tfvars` in your editor and fill in your values:

```hcl
# Example values - REPLACE WITH YOUR ACTUAL VALUES
vpc_id   = "vpc-0a1b2c3d4e5f6g7h8"
vpc_cidr = "10.0.0.0/16"

private_subnet_ids = [
  "subnet-0a1b2c3d4e5f6g7h8",  # us-east-1a
  "subnet-1a2b3c4d5e6f7g8h9",  # us-east-1b
  "subnet-2a3b4c5d6e7f8g9h0"   # us-east-1c
]

public_subnet_ids = [
  "subnet-3a4b5c6d7e8f9g0h1",  # us-east-1a
  "subnet-4a5b6c7d8e9f0g1h2",  # us-east-1b
  "subnet-5a6b7c8d9e0f1g2h3"   # us-east-1c
]

jenkins_server_ip = "10.0.1.100"  # Your Jenkins private IP
domain_name       = "yourdomain.com"  # Your domain
subdomain         = "app"  # Will create app.yourdomain.com
```

### Step 4: Initialize and Deploy Infrastructure

```bash
# Initialize Terraform
terraform init

# Validate configuration
terraform validate

# Plan the deployment (review carefully)
terraform plan -out=tfplan

# Apply the configuration
terraform apply tfplan
```

**This will take approximately 15-20 minutes.**

### Step 5: Save Terraform Outputs

After Terraform completes, save these outputs:

```bash
# Save all outputs to a file
terraform output > ../terraform-outputs.txt

# Display specific outputs
terraform output eks_cluster_name
terraform output ecr_repository_url
terraform output application_url
terraform output kubectl_config_command
```

### Step 6: Configure kubectl

```bash
# Configure kubectl to access your EKS cluster
aws eks update-kubeconfig --name laulain-eks-cluster --region us-east-1

# Verify access
kubectl get nodes
kubectl get pods --all-namespaces
```

### Step 7: Create ECR Repository (if not done by Terraform)

```bash
# Get ECR repository URL from Terraform output
ECR_URL=$(terraform output -raw ecr_repository_url)
echo $ECR_URL

# Verify ECR repository exists
aws ecr describe-repositories --repository-names laulain-web-app
```

### Step 8: Update Kubernetes Manifests

Update `kubernetes/ingress.yaml` with values from Terraform:

```bash
# Get the values
CERT_ARN=$(terraform output -raw acm_certificate_arn)
SG_ID=$(terraform output -raw alb_security_group_id)
SUBNET_IDS=$(terraform output -json public_subnet_ids | jq -r 'join(",")')
APP_URL=$(terraform output -raw route53_record_fqdn)

echo "Certificate ARN: $CERT_ARN"
echo "Security Group: $SG_ID"
echo "Subnets: $SUBNET_IDS"
echo "App URL: $APP_URL"
```

Edit `kubernetes/ingress.yaml`:
- Replace certificate ARN
- Replace security group ID
- Replace subnet IDs
- Replace host with your domain

### Step 9: Update Jenkinsfile

Edit `Jenkinsfile` with values from Terraform:

```groovy
environment {
    DOCKER_REGISTRY = '123456789012.dkr.ecr.us-east-1.amazonaws.com'  // Use your ECR URL
    EKS_CLUSTER_NAME = 'laulain-eks-cluster'  // Use your cluster name
    AWS_REGION = 'us-east-1'  // Your region
}
```

### Step 10: Configure Jenkins

On your Jenkins server:

#### A. Install Required Plugins
1. Go to Manage Jenkins → Manage Plugins
2. Install:
   - Docker Pipeline
   - Kubernetes
   - AWS Steps
   - Pipeline

#### B. Configure AWS Credentials
```bash
# On Jenkins server, verify AWS CLI is configured
aws sts get-caller-identity

# Or configure IAM role on the Jenkins EC2 instance
```

#### C. Configure kubectl on Jenkins
```bash
# On Jenkins server
aws eks update-kubeconfig --name laulain-eks-cluster --region us-east-1

# Verify
kubectl get nodes
```

#### D. Test Docker Access
```bash
# On Jenkins server
docker ps
aws ecr get-login-password --region us-east-1
```

### Step 11: Create Jenkins Pipeline

1. **New Item** → Enter name "laulain-web-app" → **Pipeline**
2. **Pipeline** section:
   - Definition: Pipeline script from SCM
   - SCM: Git
   - Repository URL: Your GitHub repo URL
   - Credentials: Add GitHub credentials
   - Branch: */main
   - Script Path: Jenkinsfile
3. **Build Triggers**:
   - Check "GitHub hook trigger for GITScm polling"
4. **Save**

### Step 12: Set Up GitHub Webhook

1. Go to your GitHub repository
2. Settings → Webhooks → Add webhook
3. Payload URL: `http://your-jenkins-ip:8080/github-webhook/`
4. Content type: application/json
5. Select: Just the push event
6. Active: ✓
7. Add webhook

### Step 13: Initial Manual Deployment

Before setting up CI/CD, do an initial manual deployment:

```bash
# Build the application
cd java-web-app-project
./scripts/build.sh

# Build and push Docker image manually
ECR_URL="123456789012.dkr.ecr.us-east-1.amazonaws.com/laulain-web-app"
docker build -t $ECR_URL:1.0.0 .

# Login to ECR
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin $ECR_URL

# Push image
docker push $ECR_URL:1.0.0

# Deploy to Kubernetes
kubectl apply -f kubernetes/deployment.yaml -n production
kubectl apply -f kubernetes/service.yaml -n production
kubectl apply -f kubernetes/ingress.yaml -n production

# Wait for deployment
kubectl rollout status deployment/laulain-web-app -n production
```

### Step 14: Verify Deployment

```bash
# Check pods
kubectl get pods -n production

# Check service
kubectl get svc -n production

# Check ingress
kubectl get ingress -n production

# Get ALB URL (wait 5-10 minutes for ALB to be ready)
kubectl get ingress laulain-web-app-ingress -n production \
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Test health endpoint
APP_URL=$(terraform output -raw application_url)
curl $APP_URL/health
```

### Step 15: Push to GitHub

```bash
# Initialize git repository
git init
git add .
git commit -m "Initial commit: Laulain Web App on EKS"

# Add remote (replace with your repo URL)
git remote add origin https://github.com/yourusername/laulain-web-app.git
git branch -M main
git push -u origin main
```

### Step 16: Test Jenkins Pipeline

1. Go to Jenkins
2. Click on your pipeline
3. Click "Build Now"
4. Watch the build progress
5. Check console output for any errors

### Step 17: Access Your Application

```bash
# Get application URL
terraform output application_url

# Or
echo "https://app.yourdomain.com"
```

Visit the URL in your browser!

## Verification Checklist

- [ ] EKS cluster is running
- [ ] Nodes are ready
- [ ] Pods are running in production namespace
- [ ] Service is created
- [ ] Ingress is created and has an address
- [ ] ALB is provisioned in AWS console
- [ ] Route53 record points to ALB
- [ ] SSL certificate is issued and validated
- [ ] Application is accessible via HTTPS
- [ ] Jenkins pipeline runs successfully
- [ ] GitHub webhook triggers builds

## Troubleshooting

### Pods not starting
```bash
kubectl describe pod <pod-name> -n production
kubectl logs <pod-name> -n production
```

### Ingress not working
```bash
kubectl describe ingress laulain-web-app-ingress -n production
kubectl logs -n kube-system deployment/aws-load-balancer-controller
```

### DNS not resolving
```bash
kubectl logs -n kube-system deployment/external-dns
nslookup app.yourdomain.com
```

### Jenkins build failing
- Check Jenkins console output
- Verify AWS credentials
- Check kubectl access from Jenkins
- Verify ECR permissions

## Maintenance

### Update application
```bash
# Make changes to code
# Commit and push
git add .
git commit -m "Update application"
git push

# Jenkins will automatically build and deploy
```

### Scale application
```bash
kubectl scale deployment laulain-web-app --replicas=5 -n production
```

### View logs
```bash
kubectl logs -f deployment/laulain-web-app -n production
```

## Cleanup

To remove everything:

```bash
# Delete Kubernetes resources
kubectl delete namespace production

# Destroy infrastructure
cd terraform
terraform destroy
```

## Support

If you encounter issues:
1. Check CloudWatch Logs
2. Review EKS cluster events
3. Check Jenkins build logs
4. Verify security groups and IAM roles

---

**Setup completed!** Your application should now be running at `https://app.yourdomain.com`
