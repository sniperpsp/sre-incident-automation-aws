#!/bin/bash
set -e

echo "Building Lambda deployment package..."

# Navigate to Lambda directory
cd "$(dirname "$0")/../lambda/incident_processor"

# Create package directory
rm -rf package
mkdir -p package

# Install dependencies
if [ -f requirements.txt ]; then
    echo "Installing dependencies..."
    pip install -r requirements.txt -t package/
fi

# Copy Lambda function
cp lambda_function.py package/

# Create ZIP file
cd package
zip -r ../lambda_function.zip .
cd ..

# Clean up
rm -rf package

echo "Lambda package created: lambda_function.zip"
echo "Size: $(du -h lambda_function.zip | cut -f1)"
