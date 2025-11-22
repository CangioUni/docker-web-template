#!/bin/bash

# Docker Web Template - Initialization Script
# This script sets up Docker, Docker Compose, and configures a containerized web environment

#======================================
# Color Definitions for Beautiful CLI
#======================================
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color
BOLD='\033[1m'

#======================================
# Helper Functions
#======================================

print_header() {
    echo -e "\n${CYAN}╔════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║${WHITE}${BOLD}  Docker Web Template - Initialization Script              ${NC}${CYAN}║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════════════╝${NC}\n"
}

print_step() {
    echo -e "${BLUE}▶${NC} ${BOLD}$1${NC}"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_info() {
    echo -e "${CYAN}ℹ${NC} $1"
}

print_section() {
    echo -e "\n${MAGENTA}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${MAGENTA}  $1${NC}"
    echo -e "${MAGENTA}═══════════════════════════════════════════════════════════════${NC}\n"
}

#======================================
# System Detection Functions
#======================================

detect_os() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        OS=$ID
        VERSION=$VERSION_ID
    else
        print_error "Cannot detect OS. /etc/os-release not found."
        exit 1
    fi
}

check_sudo() {
    SUDO_CMD=""
    if [ "$EUID" -ne 0 ]; then
        if command -v sudo &> /dev/null; then
            SUDO_CMD="sudo"
            print_info "Running with sudo privileges"
        else
            print_error "This script requires root privileges, but sudo is not available."
            exit 1
        fi
    else
        print_info "Running as root"
    fi
}

#======================================
# Docker Installation Functions
#======================================

check_docker() {
    if command -v docker &> /dev/null; then
        DOCKER_VERSION=$(docker --version | cut -d' ' -f3 | cut -d',' -f1)
        print_success "Docker is already installed (version $DOCKER_VERSION)"
        return 0
    else
        print_warning "Docker is not installed"
        return 1
    fi
}

install_docker_ubuntu() {
    print_step "Installing Docker on Ubuntu..."

    $SUDO_CMD apt update
    $SUDO_CMD apt-get install -yy ca-certificates curl gnupg lsb-release

    $SUDO_CMD mkdir -p /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | $SUDO_CMD gpg --dearmor -o /etc/apt/keyrings/docker.gpg

    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
      $(lsb_release -cs) stable" | $SUDO_CMD tee /etc/apt/sources.list.d/docker.list > /dev/null

    $SUDO_CMD apt update
    $SUDO_CMD apt-get install -yy docker-ce docker-ce-cli containerd.io docker-compose-plugin

    # Add current user to docker group
    $SUDO_CMD groupadd docker 2>/dev/null || true
    $SUDO_CMD usermod -aG docker $USER

    # Install docker-compose standalone
    $SUDO_CMD curl -L "https://github.com/docker/compose/releases/download/1.29.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    $SUDO_CMD chmod +x /usr/local/bin/docker-compose
    $SUDO_CMD ln -sf /usr/local/bin/docker-compose /usr/bin/docker-compose

    print_success "Docker installed successfully on Ubuntu"
}

install_docker_debian() {
    print_step "Installing Docker on Debian..."

    $SUDO_CMD apt update
    $SUDO_CMD apt install -yy ca-certificates curl gnupg lsb-release

    $SUDO_CMD mkdir -p /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/debian/gpg | $SUDO_CMD gpg --dearmor -o /etc/apt/keyrings/docker.gpg

    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/debian $(lsb_release -cs) stable" | $SUDO_CMD tee /etc/apt/sources.list.d/docker.list > /dev/null

    $SUDO_CMD apt update
    $SUDO_CMD apt-get install -yy docker-ce docker-ce-cli containerd.io docker-compose-plugin

    # Add current user to docker group
    $SUDO_CMD groupadd docker 2>/dev/null || true
    $SUDO_CMD usermod -aG docker $USER

    # Install docker-compose standalone
    $SUDO_CMD curl -L "https://github.com/docker/compose/releases/download/1.29.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    $SUDO_CMD chmod +x /usr/local/bin/docker-compose
    $SUDO_CMD ln -sf /usr/local/bin/docker-compose /usr/bin/docker-compose

    print_success "Docker installed successfully on Debian"
}

install_docker() {
    detect_os

    case $OS in
        ubuntu)
            install_docker_ubuntu
            ;;
        debian)
            install_docker_debian
            ;;
        *)
            print_error "Unsupported OS: $OS. This script supports Ubuntu and Debian only."
            exit 1
            ;;
    esac
}

#======================================
# Environment Setup Functions
#======================================

setup_dockers_folder() {
    print_step "Setting up dockers folder..."

    DOCKERS_DIR="$HOME/dockers"

    if [ ! -d "$DOCKERS_DIR" ]; then
        mkdir -p "$DOCKERS_DIR"
        print_success "Created dockers folder at $DOCKERS_DIR"
    else
        print_info "Dockers folder already exists at $DOCKERS_DIR"
    fi

    # Create .env file if it doesn't exist
    if [ ! -f "$DOCKERS_DIR/.env" ]; then
        cp .env.example "$DOCKERS_DIR/.env"
        print_success "Created .env file from template"
        print_warning "Please edit $DOCKERS_DIR/.env with your configuration"
    else
        print_info ".env file already exists"
    fi
}

setup_docker_network() {
    print_step "Checking Docker network..."

    NETWORK_NAME="t2_proxy"

    # Check if network exists
    if docker network ls | grep -q "$NETWORK_NAME"; then
        print_success "Docker network '$NETWORK_NAME' already exists"
    else
        print_warning "Docker network '$NETWORK_NAME' not found"

        # Ask for subnet
        echo -e "${CYAN}Please enter the subnet for the network (e.g., 192.168.90.0/24):${NC}"
        read -p "> " SUBNET

        if [ -z "$SUBNET" ]; then
            print_error "Subnet cannot be empty"
            exit 1
        fi

        # Create network
        docker network create --subnet="$SUBNET" "$NETWORK_NAME"
        print_success "Created Docker network '$NETWORK_NAME' with subnet $SUBNET"
    fi
}

setup_traefik() {
    print_step "Setting up Traefik..."

    DOCKERS_DIR="$HOME/dockers"
    TRAEFIK_DIR="$DOCKERS_DIR/traefik"

    # Create traefik directory
    mkdir -p "$TRAEFIK_DIR"

    # Copy traefik configuration files
    cp -r traefik/* "$TRAEFIK_DIR/"
    print_success "Copied Traefik configuration files"

    # Create acme.json with proper permissions
    touch "$TRAEFIK_DIR/acme.json"
    chmod 600 "$TRAEFIK_DIR/acme.json"
    print_success "Created acme.json with proper permissions (600)"
}

#======================================
# Service Template Functions
#======================================

select_services() {
    print_section "Service Selection"

    print_info "Available services:"

    TEMPLATES_DIR="./templates"
    declare -a SERVICES
    declare -a SELECTED_SERVICES

    # List all template files
    local i=1
    for template in "$TEMPLATES_DIR"/*.yml; do
        if [ -f "$template" ]; then
            SERVICE_NAME=$(basename "$template" .yml)
            SERVICES[$i]="$SERVICE_NAME"
            echo -e "  ${YELLOW}[$i]${NC} $SERVICE_NAME"
            ((i++))
        fi
    done

    echo -e "\n${CYAN}Enter the numbers of services you want to install (space-separated, e.g., '1 3 5'):${NC}"
    echo -e "${CYAN}Press Enter without input to skip additional services${NC}"
    read -p "> " CHOICES

    # Parse choices
    if [ -n "$CHOICES" ]; then
        for choice in $CHOICES; do
            if [ "$choice" -ge 1 ] && [ "$choice" -lt "$i" ]; then
                SELECTED_SERVICES+=("${SERVICES[$choice]}")
            fi
        done
    fi

    # Return selected services
    echo "${SELECTED_SERVICES[@]}"
}

build_docker_compose() {
    print_step "Building docker-compose.yml..."

    DOCKERS_DIR="$HOME/dockers"
    COMPOSE_FILE="$DOCKERS_DIR/docker-compose.yml"
    TEMPLATES_DIR="./templates"

    # Start with base docker-compose (Traefik)
    cat > "$COMPOSE_FILE" << 'EOF'
version: '3.8'

services:
  traefik:
    image: traefik:v2.10
    container_name: traefik
    restart: unless-stopped
    security_opt:
      - no-new-privileges:true
    networks:
      - t2_proxy
    ports:
      - "80:80"
      - "443:443"
    environment:
      - CF_API_EMAIL=${CF_API_EMAIL}
      - CF_DNS_API_TOKEN=${CF_DNS_API_TOKEN}
    volumes:
      - /etc/localtime:/etc/localtime:ro
      - /var/run/docker.sock:/var/run/docker.sock:ro
      - ./traefik/traefik.yml:/traefik.yml:ro
      - ./traefik/dynamic.yml:/dynamic.yml:ro
      - ./traefik/acme.json:/acme.json
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.traefik.entrypoints=http"
      - "traefik.http.routers.traefik.rule=Host(`traefik.${DOMAIN:-localhost}`)"
      - "traefik.http.middlewares.traefik-auth.basicauth.users=${TRAEFIK_DASHBOARD_AUTH}"
      - "traefik.http.middlewares.traefik-https-redirect.redirectscheme.scheme=https"
      - "traefik.http.middlewares.sslheader.headers.customrequestheaders.X-Forwarded-Proto=https"
      - "traefik.http.routers.traefik.middlewares=traefik-https-redirect"
      - "traefik.http.routers.traefik-secure.entrypoints=https"
      - "traefik.http.routers.traefik-secure.rule=Host(`traefik.${DOMAIN:-localhost}`)"
      - "traefik.http.routers.traefik-secure.middlewares=traefik-auth"
      - "traefik.http.routers.traefik-secure.tls=true"
      - "traefik.http.routers.traefik-secure.tls.certresolver=cloudflare"
      - "traefik.http.routers.traefik-secure.tls.domains[0].main=${DOMAIN:-localhost}"
      - "traefik.http.routers.traefik-secure.tls.domains[0].sans=*.${DOMAIN:-localhost}"
      - "traefik.http.routers.traefik-secure.service=api@internal"

EOF

    # Add selected services
    local services_array=($1)
    for service in "${services_array[@]}"; do
        if [ -f "$TEMPLATES_DIR/$service.yml" ]; then
            print_info "Adding $service to docker-compose.yml"
            # Append service template (skip version line if present)
            grep -v "^version:" "$TEMPLATES_DIR/$service.yml" | sed '/^$/d' >> "$COMPOSE_FILE"
            echo "" >> "$COMPOSE_FILE"
        fi
    done

    # Add networks section
    cat >> "$COMPOSE_FILE" << 'EOF'

networks:
  t2_proxy:
    external: true
EOF

    print_success "docker-compose.yml created successfully at $COMPOSE_FILE"
}

#======================================
# Main Execution
#======================================

main() {
    print_header

    # Step 1: System Detection
    print_section "Step 1: System Detection"
    detect_os
    print_success "Detected OS: $OS $VERSION"
    check_sudo

    # Step 2: Docker Installation Check
    print_section "Step 2: Docker Installation"
    if ! check_docker; then
        echo -e "${CYAN}Do you want to install Docker? (y/n):${NC}"
        read -p "> " INSTALL_DOCKER
        if [[ "$INSTALL_DOCKER" =~ ^[Yy]$ ]]; then
            install_docker
            print_warning "You may need to log out and log back in for Docker group permissions to take effect"
        else
            print_error "Docker is required to continue. Exiting."
            exit 1
        fi
    fi

    # Step 3: Environment Setup
    print_section "Step 3: Environment Setup"
    setup_dockers_folder

    # Step 4: Docker Network
    print_section "Step 4: Docker Network Configuration"
    setup_docker_network

    # Step 5: Traefik Setup
    print_section "Step 5: Traefik Configuration"
    setup_traefik

    # Step 6: Service Selection
    SELECTED=$(select_services)

    # Step 7: Build Docker Compose
    print_section "Step 6: Building Configuration"
    build_docker_compose "$SELECTED"

    # Final Summary
    print_section "Installation Complete!"
    print_success "Docker environment has been configured successfully"
    print_info "Configuration directory: $HOME/dockers"
    print_info "Next steps:"
    echo -e "  ${YELLOW}1.${NC} Edit $HOME/dockers/.env with your domain and credentials"
    echo -e "  ${YELLOW}2.${NC} Navigate to $HOME/dockers"
    echo -e "  ${YELLOW}3.${NC} Run: ${BOLD}docker-compose up -d${NC}"

    if [ -n "$SELECTED" ]; then
        echo -e "\n${GREEN}Selected services:${NC} $SELECTED"
    fi

    echo -e "\n${CYAN}╔════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║${WHITE}${BOLD}  Thank you for using Docker Web Template!                  ${NC}${CYAN}║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════════════╝${NC}\n"
}

# Run main function
main
