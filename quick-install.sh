#!/bin/bash
set -e

# Klartext Development Environment Quick Installer
# One-liner installation for the complete Klartext development environment

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[QUICK-INSTALL]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

main() {
    echo "=================================================="
    echo -e "${BLUE}Klartext Quick Install${NC}"
    echo "=================================================="
    echo
    print_status "Starting quick installation..."
    
    # Check for Homebrew
    if ! command_exists brew; then
        print_error "Homebrew is required but not installed."
        print_error "Please install Homebrew first: https://brew.sh"
        exit 1
    fi
    
    # Update Homebrew
    print_status "Updating Homebrew..."
    brew update >/dev/null 2>&1 || true
    
    # Add tap
    print_status "Adding schnaq/klartext tap..."
    brew tap schnaq/klartext >/dev/null 2>&1 || true
    
    # Install all components
    print_status "Installing all Klartext components..."
    brew install klartext-system-setup klartext-services klartext-nginx-config klartext-dev-certificates klartext-ollama-models
    
    # Start services
    print_status "Starting services..."
    brew services start postgresql@14 >/dev/null 2>&1 || true
    brew services start redis >/dev/null 2>&1 || true
    brew services start nginx >/dev/null 2>&1 || true
    brew services start ollama >/dev/null 2>&1 || true
    
    print_success "Installation complete!"
    echo
    echo "Services are starting in the background."
    echo "Check the full installation guide for next steps:"
    echo "https://github.com/schnaq/homebrew-klartext/blob/main/USAGE.md"
}

main "$@"