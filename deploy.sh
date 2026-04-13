#!/bin/bash

# Deploy script for NutriScan Pro
# Usage: ./deploy.sh [server_ip]

set -e

SERVER_IP=${1:-188.68.223.230}
SERVER_USER=${2:-root}
APP_DIR="/opt/nutriscan-pro"
PORT=1000

echo "🚀 Deploying NutriScan Pro to $SERVER_IP:$PORT"

# Check if .env exists
if [ ! -f .env ]; then
    echo "❌ Error: .env file not found!"
    echo "📝 Please copy .env.example to .env and fill in the values"
    exit 1
fi

# Copy files to server
echo "📦 Copying files to server..."
rsync -avz --exclude 'node_modules' --exclude '__pycache__' --exclude '.git' \
    --exclude 'build' --exclude '.dart_tool' --exclude '*.db' \
    ./ $SERVER_USER@$SERVER_IP:$APP_DIR/

# SSH and deploy
echo "🔧 Setting up on server..."
ssh $SERVER_USER@$SERVER_IP << EOF
    set -e
    cd $APP_DIR
    
    # Create .env if not exists
    if [ ! -f .env ]; then
        cp .env.example .env
        echo "⚠️  Please edit .env file with production values!"
    fi
    
    # Stop existing containers
    docker-compose down || true
    
    # Build and start
    docker-compose build --no-cache
    docker-compose up -d
    
    # Show logs
    echo "📋 Container status:"
    docker-compose ps
    
    echo "✅ Deployment complete!"
    echo "🌐 API available at: http://$SERVER_IP:$PORT/api"
    echo "🌐 Landing page: http://$SERVER_IP:$PORT"
EOF

echo "✅ Deployment finished!"
echo "🌐 Access your app at: http://$SERVER_IP:$PORT"


