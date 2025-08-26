#!/bin/bash
set -e

# Klartext Development Environment Installer
# This script sets up the complete Klartext development environment using Homebrew

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to check if Homebrew is installed
check_homebrew() {
    print_status "Checking for Homebrew installation..."
    if ! command_exists brew; then
        print_error "Homebrew is not installed. Please install Homebrew first:"
        print_error "Visit: https://brew.sh"
        exit 1
    fi
    print_success "Homebrew is installed"
}

# Function to update Homebrew
update_homebrew() {
    print_status "Updating Homebrew..."
    brew update || {
        print_warning "Failed to update Homebrew, continuing anyway..."
    }
}

# Function to add the tap
add_tap() {
    print_status "Adding schnaq/klartext tap..."
    if brew tap | grep -q "schnaq/klartext"; then
        print_success "Tap already exists"
    else
        brew tap schnaq/klartext || {
            print_error "Failed to add tap"
            exit 1
        }
        print_success "Tap added successfully"
    fi
}

# Function to install a formula with error handling
install_formula() {
    local formula=$1
    local description=$2
    
    print_status "Installing $formula ($description)..."
    
    if brew list "$formula" >/dev/null 2>&1; then
        print_success "$formula is already installed"
        return 0
    fi
    
    if brew install "$formula"; then
        print_success "$formula installed successfully"
    else
        print_error "Failed to install $formula"
        return 1
    fi
}

# Function to start services
start_services() {
    print_status "Starting essential services..."
    
    # Start PostgreSQL
    if brew services list | grep -q "postgresql@14.*started"; then
        print_success "PostgreSQL is already running"
    else
        print_status "Starting PostgreSQL..."
        brew services start postgresql@14 || print_warning "Failed to start PostgreSQL"
    fi
    
    # Start Redis
    if brew services list | grep -q "redis.*started"; then
        print_success "Redis is already running"
    else
        print_status "Starting Redis..."
        brew services start redis || print_warning "Failed to start Redis"
    fi
    
    # Start Nginx
    if brew services list | grep -q "nginx.*started"; then
        print_success "Nginx is already running"
    else
        print_status "Starting Nginx..."
        brew services start nginx || print_warning "Failed to start Nginx"
    fi
    
    # Start Ollama
    if brew services list | grep -q "ollama.*started"; then
        print_success "Ollama is already running"
    else
        print_status "Starting Ollama..."
        brew services start ollama || print_warning "Failed to start Ollama"
    fi
}

# Function to verify installation
verify_installation() {
    print_status "Verifying installation..."
    
    local errors=0
    
    # Check Node.js
    if command_exists node; then
        print_success "Node.js $(node --version) is available"
    else
        print_error "Node.js is not available"
        ((errors++))
    fi
    
    # Check PostgreSQL client
    if command_exists psql; then
        print_success "PostgreSQL client is available"
    else
        print_error "PostgreSQL client is not available"
        ((errors++))
    fi
    
    # Check Redis client
    if command_exists redis-cli; then
        print_success "Redis client is available"
        if redis-cli ping >/dev/null 2>&1; then
            print_success "Redis server is responding"
        else
            print_warning "Redis server is not responding"
        fi
    else
        print_error "Redis client is not available"
        ((errors++))
    fi
    
    # Check Nginx
    if command_exists nginx; then
        print_success "Nginx is available"
        if nginx -t >/dev/null 2>&1; then
            print_success "Nginx configuration is valid"
        else
            print_warning "Nginx configuration has issues"
        fi
    else
        print_error "Nginx is not available"
        ((errors++))
    fi
    
    # Check Ollama
    if command_exists ollama; then
        print_success "Ollama is available"
        if ollama list >/dev/null 2>&1; then
            print_success "Ollama is responding"
        else
            print_warning "Ollama is not responding"
        fi
    else
        print_error "Ollama is not available"
        ((errors++))
    fi
    
    if [ $errors -eq 0 ]; then
        print_success "All components verified successfully!"
    else
        print_warning "$errors component(s) had issues"
    fi
}

# Function to display post-installation instructions
show_post_install() {
    echo
    echo "=================================================="
    echo -e "${GREEN}Klartext Development Environment Installation Complete!${NC}"
    echo "=================================================="
    echo
    echo "What's been installed:"
    echo "  • System tools and dependencies"
    echo "  • PostgreSQL and Redis databases"
    echo "  • Nginx reverse proxy with SSL"
    echo "  • Development SSL certificates"
    echo "  • Ollama AI models platform"
    echo
    echo "Services started:"
    echo "  • PostgreSQL: localhost:5432"
    echo "  • Redis: localhost:6379"
    echo "  • Nginx: localhost:80, localhost:443"
    echo "  • Ollama API: localhost:11434"
    echo
    echo "Development domains (with SSL):"
    echo "  • https://klartext.local"
    echo "  • https://api.klartext.local"
    echo "  • https://admin.klartext.local"
    echo
    echo "Next steps:"
    echo "  1. Read the usage guide: https://github.com/schnaq/homebrew-klartext/blob/main/USAGE.md"
    echo "  2. Create your development database:"
    echo "     createdb klartext_development"
    echo "  3. Test Redis connection:"
    echo "     redis-cli ping"
    echo "  4. Test Ollama:"
    echo "     ollama run llama2:7b"
    echo
    echo "For troubleshooting and advanced configuration, see:"
    echo "  https://github.com/schnaq/homebrew-klartext/blob/main/USAGE.md"
    echo
}

# Main installation function
main() {
    local failed_installs=()
    
    echo "=================================================="
    echo -e "${BLUE}Klartext Development Environment Installer${NC}"
    echo "=================================================="
    echo
    
    # Check prerequisites
    check_homebrew
    update_homebrew
    add_tap
    
    echo
    print_status "Installing Klartext components..."
    echo
    
    # Install each component
    install_formula "klartext-system-setup" "essential development tools" || failed_installs+=("klartext-system-setup")
    install_formula "klartext-services" "database and application services" || failed_installs+=("klartext-services")
    install_formula "klartext-nginx-config" "reverse proxy configuration" || failed_installs+=("klartext-nginx-config")
    install_formula "klartext-dev-certificates" "development SSL certificates" || failed_installs+=("klartext-dev-certificates")
    install_formula "klartext-ollama-models" "AI/ML models platform" || failed_installs+=("klartext-ollama-models")
    
    echo
    
    # Report any failures
    if [ ${#failed_installs[@]} -gt 0 ]; then
        print_warning "Some components failed to install:"
        for formula in "${failed_installs[@]}"; do
            print_warning "  • $formula"
        done
        echo
        print_status "Continuing with available components..."
    fi
    
    # Start services
    start_services
    
    echo
    
    # Verify installation
    verify_installation
    
    # Show post-installation instructions
    show_post_install
}

# Run the installer
main "$@"