#!/bin/bash
# Test script for codex-skill-autodeploy

set -e

echo "Running codex-skill-autodeploy tests..."

npm test -- --coverage

echo "Tests complete!"
