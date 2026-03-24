#!/bin/bash
# Build script for codex-skill-autodeploy

set -e

echo "Building codex-skill-autodeploy..."

# Install dependencies if needed
if [ ! -d "node_modules" ]; then
  echo "Installing dependencies..."
  npm install
fi

# Type check
echo "Running type check..."
npm run typecheck

# Build
echo "Compiling TypeScript..."
npm run build

echo "Build complete!"
