#!/bin/bash

#############################################################
# Build Script for Laulain Web Application
# This script builds the Java application using Maven
#############################################################

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
APP_NAME="laulain-web-app"
APP_VERSION="1.0.0"
BUILD_DIR="target"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Building $APP_NAME v$APP_VERSION${NC}"
echo -e "${GREEN}========================================${NC}"

# Check if Maven is installed
if ! command -v mvn &> /dev/null; then
    echo -e "${RED}Error: Maven is not installed${NC}"
    exit 1
fi

# Check Java version
echo -e "${YELLOW}Checking Java version...${NC}"
java -version

# Clean previous builds
echo -e "${YELLOW}Cleaning previous builds...${NC}"
mvn clean

# Run tests
echo -e "${YELLOW}Running tests...${NC}"
mvn test

# Build the application
echo -e "${YELLOW}Building the application...${NC}"
mvn package -DskipTests

# Check if WAR file was created
WAR_FILE="${BUILD_DIR}/${APP_NAME}-${APP_VERSION}.war"
if [ ! -f "$WAR_FILE" ]; then
    echo -e "${RED}Error: WAR file not found at $WAR_FILE${NC}"
    exit 1
fi

# Display build information
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Build completed successfully!${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "WAR file location: ${GREEN}$WAR_FILE${NC}"
echo -e "WAR file size: ${GREEN}$(du -h $WAR_FILE | cut -f1)${NC}"
ls -lh $WAR_FILE

echo -e "${GREEN}You can now build the Docker image using:${NC}"
echo -e "${YELLOW}docker build -t $APP_NAME:$APP_VERSION .${NC}"
