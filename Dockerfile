# Multi-stage Dockerfile for Java Web Application
# Stage 1: Build stage
FROM maven:3.9-eclipse-temurin-11 AS builder

# Set working directory
WORKDIR /app

# Copy pom.xml first for better layer caching
COPY pom.xml .

# Download dependencies (cached if pom.xml hasn't changed)
RUN mvn dependency:go-offline -B

# Copy source code
COPY src ./src

# Build the application
RUN mvn clean package -DskipTests

# Stage 2: Runtime stage
FROM tomcat:9-jdk11-openjdk-slim

# Remove default webapps
RUN rm -rf /usr/local/tomcat/webapps/*

# Copy the WAR file from builder stage
COPY --from=builder /app/target/*.war /usr/local/tomcat/webapps/ROOT.war

# Set environment variables
ENV CATALINA_OPTS="-Xms256m -Xmx512m"
ENV JAVA_OPTS="-Djava.security.egd=file:/dev/./urandom"

# Expose port 8080
EXPOSE 8080

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:8080/health/live || exit 1

# Add labels for metadata
LABEL maintainer="Alain Foryim <alain@laulain.com>"
LABEL application="Laulain Web Application"
LABEL version="1.0.0"
LABEL description="Simple Java Web Application deployed on AWS EKS"

# Start Tomcat
CMD ["catalina.sh", "run"]
