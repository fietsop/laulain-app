#!/bin/bash

#############################################################
# Deployment Script for Laulain Web Application
# This script builds, containerizes, and deploys the app
#############################################################

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration - UPDATE THESE VALUES
APP_NAME="laulain-web-app"
APP_VERSION="1.0.0"
AWS_REGION="us-east-1"
ECR_REGISTRY="123456789012.dkr.ecr.us-east-1.amazonaws.com"  # UPDATE THIS
EKS_CLUSTER_NAME="laulain-eks-cluster"
K8S_NAMESPACE="production"

# Derived variables
DOCKER_IMAGE="${ECR_REGISTRY}/${APP_NAME}"
GIT_COMMIT=$(git rev-parse --short HEAD 2>/dev/null || echo "unknown")
BUILD_TAG="${APP_VERSION}-${GIT_COMMIT}-$(date +%Y%m%d%H%M%S)"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Deploying $APP_NAME${NC}"
echo -e "${BLUE}Build Tag: $BUILD_TAG${NC}"
echo -e "${BLUE}========================================${NC}"

# Function to print step
print_step() {
    echo -e "${YELLOW}
>>> $1${NC}"
}

# Step 1: Build the application
print_step "Step 1: Building Java application with Maven"
./scripts/build.sh

# Step 2: Build Docker image
print_step "Step 2: Building Docker image"
docker build -t ${DOCKER_IMAGE}:${BUILD_TAG} .
docker tag ${DOCKER_IMAGE}:${BUILD_TAG} ${DOCKER_IMAGE}:latest

echo -e "${GREEN}Docker image built successfully${NC}"

# Step 3: Login to ECR
print_step "Step 3: Logging in to Amazon ECR"
aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${ECR_REGISTRY}

# Step 4: Push Docker image to ECR
print_step "Step 4: Pushing Docker image to ECR"
docker push ${DOCKER_IMAGE}:${BUILD_TAG}
docker push ${DOCKER_IMAGE}:latest

echo -e "${GREEN}Docker image pushed to ECR successfully${NC}"

# Step 5: Update Kubernetes manifests
print_step "Step 5: Updating Kubernetes manifests"
sed -i.bak "s|image:.*|image: ${DOCKER_IMAGE}:${BUILD_TAG}|g" kubernetes/deployment.yaml
echo -e "${GREEN}Kubernetes manifests updated${NC}"

# Step 6: Update kubeconfig for EKS
print_step "Step 6: Updating kubeconfig for EKS cluster"
aws eks update-kubeconfig --name ${EKS_CLUSTER_NAME} --region ${AWS_REGION}

# Step 7: Create namespace if it doesn't exist
print_step "Step 7: Ensuring namespace exists"
kubectl create namespace ${K8S_NAMESPACE} --dry-run=client -o yaml | kubectl apply -f -

# Step 8: Deploy to Kubernetes
print_step "Step 8: Deploying to Kubernetes"
kubectl apply -f kubernetes/deployment.yaml -n ${K8S_NAMESPACE}
kubectl apply -f kubernetes/service.yaml -n ${K8S_NAMESPACE}
kubectl apply -f kubernetes/ingress.yaml -n ${K8S_NAMESPACE}

# Step 9: Wait for deployment to complete
print_step "Step 9: Waiting for deployment to complete"
kubectl rollout status deployment/${APP_NAME} -n ${K8S_NAMESPACE} --timeout=5m

# Step 10: Verify deployment
print_step "Step 10: Verifying deployment"
echo -e "${GREEN}Pods:${NC}"
kubectl get pods -n ${K8S_NAMESPACE} -l app=${APP_NAME}

echo -e "${GREEN}Services:${NC}"
kubectl get svc -n ${K8S_NAMESPACE} -l app=${APP_NAME}

echo -e "${GREEN}Ingress:${NC}"
kubectl get ingress -n ${K8S_NAMESPACE}

# Step 11: Get application URL
print_step "Step 11: Getting application URL"
INGRESS_HOST=$(kubectl get ingress ${APP_NAME}-ingress -n ${K8S_NAMESPACE} -o jsonpath='{.spec.rules[0].host}' 2>/dev/null || echo "Not configured")
echo -e "${GREEN}Application URL: https://${INGRESS_HOST}${NC}"

# Clean up
print_step "Cleaning up"
docker rmi ${DOCKER_IMAGE}:${BUILD_TAG} || true
docker rmi ${DOCKER_IMAGE}:latest || true

# Restore backup of deployment file
mv kubernetes/deployment.yaml.bak kubernetes/deployment.yaml || true

echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}Deployment completed successfully!${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}Build Tag:${NC} ${BUILD_TAG}"
echo -e "${GREEN}Docker Image:${NC} ${DOCKER_IMAGE}:${BUILD_TAG}"
echo -e "${GREEN}Application URL:${NC} https://${INGRESS_HOST}"
echo -e "${BLUE}========================================${NC}"
