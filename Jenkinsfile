pipeline {
    agent any
    
    environment {
        // Application settings
        APP_NAME = 'laulain-web-app'
        APP_VERSION = '1.0.0'
        
        // Docker settings - CHANGE THESE
        DOCKER_REGISTRY = '123456789012.dkr.ecr.us-east-1.amazonaws.com' // Your ECR registry URL
        DOCKER_IMAGE = "${DOCKER_REGISTRY}/${APP_NAME}"
        AWS_REGION = 'us-east-1' // Your AWS region
        
        // Kubernetes settings
        EKS_CLUSTER_NAME = 'laulain-eks-cluster'
        K8S_NAMESPACE = 'production'
        
        // Maven settings
        MAVEN_OPTS = '-Xmx512m'
    }
    
    tools {
        maven 'Maven-3.9' // Configure this in Jenkins Global Tool Configuration
        jdk 'JDK-11'      // Configure this in Jenkins Global Tool Configuration
    }
    
    stages {
        stage('Checkout') {
            steps {
                echo '========== Checking out source code =========='
                checkout scm
                script {
                    // Get Git commit info
                    env.GIT_COMMIT_SHORT = sh(
                        script: "git rev-parse --short HEAD",
                        returnStdout: true
                    ).trim()
                    env.BUILD_TAG = "${APP_VERSION}-${env.GIT_COMMIT_SHORT}-${env.BUILD_NUMBER}"
                }
                echo "Build Tag: ${env.BUILD_TAG}"
            }
        }
        
        stage('Build') {
            steps {
                echo '========== Building with Maven =========='
                sh '''
                    mvn clean package -DskipTests
                    ls -lh target/
                '''
            }
        }
        
        stage('Test') {
            steps {
                echo '========== Running Tests =========='
                sh 'mvn test'
            }
            post {
                always {
                    junit allowEmptyResults: true, testResults: '**/target/surefire-reports/*.xml'
                }
            }
        }
        
        stage('Code Quality Analysis') {
            steps {
                echo '========== Running Code Quality Checks =========='
                sh 'mvn verify'
            }
        }
        
        stage('Docker Build') {
            steps {
                echo '========== Building Docker Image =========='
                script {
                    docker.build("${DOCKER_IMAGE}:${BUILD_TAG}")
                    docker.build("${DOCKER_IMAGE}:latest")
                }
            }
        }
        
        stage('Docker Push to ECR') {
            steps {
                echo '========== Pushing Docker Image to AWS ECR =========='
                script {
                    sh """
                        # Login to ECR
                        aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${DOCKER_REGISTRY}
                        
                        # Push images
                        docker push ${DOCKER_IMAGE}:${BUILD_TAG}
                        docker push ${DOCKER_IMAGE}:latest
                        
                        # Cleanup local images to save space
                        docker rmi ${DOCKER_IMAGE}:${BUILD_TAG} || true
                        docker rmi ${DOCKER_IMAGE}:latest || true
                    """
                }
            }
        }
        
        stage('Update Kubernetes Manifests') {
            steps {
                echo '========== Updating Kubernetes Deployment Manifest =========='
                script {
                    sh """
                        # Update the image tag in deployment.yaml
                        sed -i 's|image:.*|image: ${DOCKER_IMAGE}:${BUILD_TAG}|g' kubernetes/deployment.yaml
                        
                        # Verify the change
                        grep "image:" kubernetes/deployment.yaml
                    """
                }
            }
        }
        
        stage('Deploy to EKS') {
            steps {
                echo '========== Deploying to AWS EKS =========='
                script {
                    sh """
                        # Update kubeconfig for EKS cluster
                        aws eks update-kubeconfig --name ${EKS_CLUSTER_NAME} --region ${AWS_REGION}
                        
                        # Create namespace if it doesn't exist
                        kubectl create namespace ${K8S_NAMESPACE} --dry-run=client -o yaml | kubectl apply -f -
                        
                        # Apply Kubernetes manifests
                        kubectl apply -f kubernetes/deployment.yaml -n ${K8S_NAMESPACE}
                        kubectl apply -f kubernetes/service.yaml -n ${K8S_NAMESPACE}
                        kubectl apply -f kubernetes/ingress.yaml -n ${K8S_NAMESPACE}
                        
                        # Wait for deployment to complete
                        kubectl rollout status deployment/${APP_NAME} -n ${K8S_NAMESPACE} --timeout=5m
                        
                        # Verify deployment
                        kubectl get pods -n ${K8S_NAMESPACE} -l app=${APP_NAME}
                        kubectl get svc -n ${K8S_NAMESPACE} -l app=${APP_NAME}
                    """
                }
            }
        }
        
        stage('Verify Deployment') {
            steps {
                echo '========== Verifying Deployment =========='
                script {
                    sh """
                        # Get the service details
                        kubectl get svc ${APP_NAME} -n ${K8S_NAMESPACE}
                        
                        # Get pod status
                        kubectl get pods -n ${K8S_NAMESPACE} -l app=${APP_NAME}
                        
                        # Check if pods are running
                        kubectl wait --for=condition=ready pod -l app=${APP_NAME} -n ${K8S_NAMESPACE} --timeout=300s
                        
                        echo "Deployment successful!"
                        echo "Application URL will be available via the ALB"
                    """
                }
            }
        }
    }
    
    post {
        success {
            echo '========== Pipeline Succeeded! =========='
            echo "Application deployed successfully with tag: ${BUILD_TAG}"
            echo "Check your Route53 domain for the application"
        }
        failure {
            echo '========== Pipeline Failed! =========='
            echo 'Check the logs for details'
        }
        always {
            echo '========== Cleaning up workspace =========='
            cleanWs()
        }
    }
}
