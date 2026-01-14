# Laulain Web Application

A production-ready Java web application deployed on AWS EKS using Jenkins CI/CD pipeline with ALB and Route53 integration.

## 📋 Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Project Structure](#project-structure)
- [Quick Start](#quick-start)
- [Detailed Instructions](#detailed-instructions)
  - [1. Building the Application](#1-building-the-application)
  - [2. Containerizing the Application](#2-containerizing-the-application)
  - [3. Deploying Infrastructure](#3-deploying-infrastructure)
  - [4. Setting up Jenkins CI/CD](#4-setting-up-jenkins-cicd)
  - [5. Deploying to Kubernetes](#5-deploying-to-kubernetes)
- [Configuration](#configuration)
- [Monitoring and Troubleshooting](#monitoring-and-troubleshooting)
- [Cleanup](#cleanup)

## 🎯 Overview

This project demonstrates a complete enterprise-grade deployment pipeline:

- **Java Web Application** with Servlets and JSP
- **Maven** for build management
- **Docker** for containerization
- **AWS ECR** for container registry
- **AWS EKS** for Kubernetes orchestration
- **Jenkins** for CI/CD automation
- **AWS ALB** for load balancing
- **Route53** for DNS management
- **Terraform** for infrastructure as code

## 🏗️ Architecture

```
┌─────────────┐      ┌──────────────┐      ┌─────────────┐
│   GitHub    │─────▶│   Jenkins    │─────▶│   AWS ECR   │
│ (Source)    │      │   (CI/CD)    │      │  (Registry) │
└─────────────┘      └──────────────┘      └─────────────┘
                             │
                             ▼
                     ┌──────────────┐
                     │   AWS EKS    │
                     │  (Kubernetes)│
                     └──────────────┘
                             │
                     ┌───────┴────────┐
                     ▼                ▼
              ┌──────────┐     ┌──────────┐
              │   ALB    │────▶│  Pods    │
              └──────────┘     └──────────┘
                     │
                     ▼
              ┌──────────────┐
              │   Route53    │
              │ (app.domain) │
              └──────────────┘
```

## 📦 Prerequisites

### Local Development
- Java 11 or higher
- Maven 3.6 or higher
- Docker
- Git
- AWS CLI configured with appropriate credentials
- kubectl
- Terraform 1.6+

### AWS Resources (Required)
- Existing VPC with:
  - Private subnets (for EKS nodes)
  - Public subnets (for ALB)
  - Internet Gateway
  - NAT Gateway
- Ubuntu server with:
  - Docker installed
  - Jenkins installed
  - Maven installed
  - Git installed
  - kubectl installed
  - AWS CLI configured
- Route53 hosted zone for your domain
- AWS Account with appropriate IAM permissions

## 📁 Project Structure

```
java-web-app-project/
├── src/
│   └── main/
│       ├── java/com/laulain/webapp/
│       │   ├── HelloServlet.java          # Main application servlet
│       │   └── HealthCheckServlet.java    # Health check endpoints
│       ├── webapp/
│       │   ├── WEB-INF/
│       │   │   └── web.xml                # Web app configuration
│       │   └── index.jsp                  # Homepage
│       └── resources/
├── pom.xml                                 # Maven build configuration
├── Dockerfile                              # Docker image definition
├── .dockerignore
├── Jenkinsfile                             # CI/CD pipeline definition
├── kubernetes/
│   ├── deployment.yaml                     # K8s deployment with HPA
│   ├── service.yaml                        # K8s service
│   └── ingress.yaml                        # ALB ingress configuration
├── terraform/
│   ├── main.tf                             # Main Terraform configuration
│   ├── variables.tf                        # Input variables
│   ├── outputs.tf                          # Output values
│   ├── eks.tf                              # EKS cluster configuration
│   ├── alb.tf                              # ALB configuration
│   ├── route53.tf                          # Route53 and DNS
│   ├── iam.tf                              # IAM roles and policies
│   └── terraform.tfvars.example            # Example configuration
├── scripts/
│   ├── build.sh                            # Build script
│   └── deploy.sh                           # Deployment script
├── README.md
└── .gitignore
```

## 🚀 Quick Start

### 1. Clone and Configure

```bash
# Clone the repository
git clone <your-repo-url>
cd java-web-app-project

# Copy and edit Terraform variables
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your actual values
```

### 2. Deploy Infrastructure

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

### 3. Configure Jenkins

Update Jenkinsfile with output values from Terraform:
- `DOCKER_REGISTRY`: Use the ECR repository URL from outputs
- `EKS_CLUSTER_NAME`: Use the cluster name from outputs

### 4. Update Kubernetes Manifests

Update `kubernetes/ingress.yaml` with values from Terraform outputs:
- Certificate ARN
- Security Group ID
- Subnet IDs
- Domain name

### 5. Push to GitHub and Deploy

```bash
git add .
git commit -m "Initial deployment configuration"
git push origin main
```

Configure Jenkins pipeline to trigger on push.

## 📖 Detailed Instructions

### 1. Building the Application

#### Manual Build

```bash
# Run the build script
chmod +x scripts/build.sh
./scripts/build.sh

# Or build manually with Maven
mvn clean package

# The WAR file will be at: target/laulain-web-app-1.0.0.war
```

#### Build Output
- **Artifact**: `target/laulain-web-app-1.0.0.war`
- **Type**: Java Web Archive (WAR)
- **Size**: ~5-10 MB

### 2. Containerizing the Application

#### Build Docker Image

```bash
# Build the image
docker build -t laulain-web-app:1.0.0 .

# Test the image locally
docker run -p 8080:8080 laulain-web-app:1.0.0

# Access at: http://localhost:8080
```

#### Push to ECR

```bash
# Login to ECR
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin \
  123456789012.dkr.ecr.us-east-1.amazonaws.com

# Tag the image
docker tag laulain-web-app:1.0.0 \
  123456789012.dkr.ecr.us-east-1.amazonaws.com/laulain-web-app:1.0.0

# Push to ECR
docker push 123456789012.dkr.ecr.us-east-1.amazonaws.com/laulain-web-app:1.0.0
```

### 3. Deploying Infrastructure

#### Prerequisites Configuration

1. **Edit terraform.tfvars**:
```hcl
# Required values
vpc_id                = "vpc-xxxxxxxxxxxxxxxxx"
vpc_cidr              = "10.0.0.0/16"
private_subnet_ids    = ["subnet-xxx", "subnet-yyy", "subnet-zzz"]
public_subnet_ids     = ["subnet-aaa", "subnet-bbb", "subnet-ccc"]
jenkins_server_ip     = "10.0.1.100"
domain_name           = "yourdomain.com"
```

2. **Initialize Terraform**:
```bash
cd terraform
terraform init
```

3. **Plan the deployment**:
```bash
terraform plan
```

4. **Apply the configuration**:
```bash
terraform apply
```

#### What Gets Created

- **EKS Cluster** with managed node groups
- **ECR Repository** for Docker images
- **Security Groups** for ALB and EKS
- **IAM Roles** for:
  - EKS nodes
  - AWS Load Balancer Controller
  - External DNS
  - Cluster Autoscaler
  - Jenkins deployment
- **Route53 Records** for your application
- **ACM Certificate** for SSL/TLS
- **Kubernetes Add-ons**:
  - AWS Load Balancer Controller
  - External DNS
  - Cluster Autoscaler
  - Metrics Server

#### Important Outputs

After `terraform apply`, note these outputs:
```
eks_cluster_name              = "laulain-eks-cluster"
ecr_repository_url            = "123456789012.dkr.ecr.us-east-1.amazonaws.com/laulain-web-app"
application_url               = "https://app.yourdomain.com"
kubectl_config_command        = "aws eks update-kubeconfig ..."
```

### 4. Setting up Jenkins CI/CD

#### Configure Jenkins

1. **Install Required Plugins**:
   - Docker Pipeline
   - Kubernetes
   - AWS Credentials
   - Pipeline

2. **Configure AWS Credentials**:
   - Add AWS credentials in Jenkins
   - Or attach IAM role to Jenkins instance

3. **Create Pipeline Job**:
   - New Item → Pipeline
   - Configure GitHub repository
   - Point to Jenkinsfile
   - Set up webhook for automatic builds

4. **Update Jenkinsfile**:
```groovy
environment {
    DOCKER_REGISTRY = '123456789012.dkr.ecr.us-east-1.amazonaws.com'
    EKS_CLUSTER_NAME = 'laulain-eks-cluster'
    AWS_REGION = 'us-east-1'
}
```

#### Configure kubectl on Jenkins

```bash
# On Jenkins server
aws eks update-kubeconfig --name laulain-eks-cluster --region us-east-1

# Verify access
kubectl get nodes
```

### 5. Deploying to Kubernetes

#### Manual Deployment

```bash
# Configure kubectl
aws eks update-kubeconfig --name laulain-eks-cluster --region us-east-1

# Create namespace
kubectl create namespace production

# Deploy application
kubectl apply -f kubernetes/deployment.yaml
kubectl apply -f kubernetes/service.yaml
kubectl apply -f kubernetes/ingress.yaml

# Check status
kubectl get pods -n production
kubectl get svc -n production
kubectl get ingress -n production
```

#### Automated Deployment via Jenkins

1. Push changes to GitHub
2. Jenkins automatically:
   - Builds the application
   - Creates Docker image
   - Pushes to ECR
   - Updates Kubernetes deployment
   - Verifies deployment

#### Verify Deployment

```bash
# Check pods
kubectl get pods -n production -l app=laulain-web-app

# Check service
kubectl get svc laulain-web-app -n production

# Check ingress
kubectl get ingress laulain-web-app-ingress -n production

# View logs
kubectl logs -f deployment/laulain-web-app -n production

# Access the application
curl https://app.yourdomain.com/health
```

## ⚙️ Configuration

### Environment Variables

The application supports these environment variables:

- `JAVA_OPTS`: JVM options (default: `-Xms256m -Xmx512m`)
- `CATALINA_OPTS`: Tomcat options
- `APP_VERSION`: Application version
- `ENVIRONMENT`: Deployment environment

### Kubernetes Resources

**Resource Requests and Limits**:
- Memory Request: 512Mi
- Memory Limit: 1Gi
- CPU Request: 250m
- CPU Limit: 500m

**Auto-scaling**:
- Min Replicas: 3
- Max Replicas: 10
- Target CPU: 70%
- Target Memory: 80%

### Health Checks

- **Liveness**: `/health/live` - Checks if container is alive
- **Readiness**: `/health/ready` - Checks if container is ready for traffic
- **Startup**: Initial health check during startup

## 🔍 Monitoring and Troubleshooting

### View Logs

```bash
# Application logs
kubectl logs -f deployment/laulain-web-app -n production

# Previous container logs
kubectl logs deployment/laulain-web-app -n production --previous

# All pods logs
kubectl logs -l app=laulain-web-app -n production --tail=100
```

### Check Pod Status

```bash
# Get pod details
kubectl describe pod <pod-name> -n production

# Get events
kubectl get events -n production --sort-by='.lastTimestamp'

# Check resource usage
kubectl top pods -n production
kubectl top nodes
```

### Debug Container

```bash
# Execute into running container
kubectl exec -it <pod-name> -n production -- /bin/bash

# Check application health
kubectl exec <pod-name> -n production -- curl localhost:8080/health
```

### Common Issues

#### Pods Not Starting
```bash
# Check pod events
kubectl describe pod <pod-name> -n production

# Common causes:
# - Image pull errors (check ECR permissions)
# - Resource limits (check node capacity)
# - Configuration errors (check ConfigMaps/Secrets)
```

#### ALB Not Working
```bash
# Check ingress
kubectl describe ingress laulain-web-app-ingress -n production

# Verify AWS Load Balancer Controller
kubectl logs -n kube-system deployment/aws-load-balancer-controller

# Check security groups allow traffic
```

#### DNS Not Resolving
```bash
# Check External DNS logs
kubectl logs -n kube-system deployment/external-dns

# Verify Route53 record
aws route53 list-resource-record-sets --hosted-zone-id <zone-id>
```

## 🗑️ Cleanup

### Remove Kubernetes Resources

```bash
kubectl delete -f kubernetes/ -n production
kubectl delete namespace production
```

### Destroy Infrastructure

```bash
cd terraform
terraform destroy
```

**Warning**: This will delete:
- EKS cluster and all running workloads
- ECR repository and all images
- Load balancers
- Security groups
- IAM roles and policies

## 📞 Support

For issues or questions:
- Check CloudWatch Logs
- Review EKS cluster logs
- Check Jenkins build logs
- Contact: Alain Foryim

## 📄 License

Copyright © 2025 Laulain TrueCare Home Health Agency

---

**Built by Alain Foryim** | Deployed via Jenkins CI/CD on AWS EKS
