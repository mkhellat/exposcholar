#!/bin/bash

# ExpoScholar VPS Deployment Script
# Automated deployment for VPS servers

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Print functions
info() { echo -e "${BLUE}[INFO]${NC} $1"; }
success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1" >&2; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }

# Configuration
DEPLOYMENT_TYPE="docker-compose"  # docker-compose, kubernetes, manual
DOMAIN_NAME=""
EMAIL=""
DB_PASSWORD=""
SECRET_KEY=""
ALLOWED_HOSTS=""

# Help function
show_help() {
    cat << EOF
ExpoScholar VPS Deployment Script

USAGE: $0 [OPTIONS]

OPTIONS:
    --type TYPE           Deployment type: docker-compose, kubernetes, manual (default: docker-compose)
    --domain DOMAIN       Domain name for the application
    --email EMAIL         Email for SSL certificate
    --db-password PASS    Database password
    --secret-key KEY      Django secret key
    --allowed-hosts HOSTS Comma-separated list of allowed hosts
    --help                Show this help

EXAMPLES:
    $0 --type docker-compose --domain example.com --email admin@example.com
    $0 --type kubernetes --domain example.com --email admin@example.com
    $0 --type manual --domain example.com --email admin@example.com

EOF
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --type)
            DEPLOYMENT_TYPE="$2"
            shift 2
            ;;
        --domain)
            DOMAIN_NAME="$2"
            shift 2
            ;;
        --email)
            EMAIL="$2"
            shift 2
            ;;
        --db-password)
            DB_PASSWORD="$2"
            shift 2
            ;;
        --secret-key)
            SECRET_KEY="$2"
            shift 2
            ;;
        --allowed-hosts)
            ALLOWED_HOSTS="$2"
            shift 2
            ;;
        --help)
            show_help
            exit 0
            ;;
        *)
            error "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# Check if running as root
check_root() {
    if [[ $EUID -eq 0 ]]; then
        error "This script should not be run as root"
        error "Please run as a regular user with sudo privileges"
        exit 1
    fi
}

# Check system requirements
check_system() {
    info "Checking system requirements..."
    
    # Check OS
    if [[ ! -f /etc/os-release ]]; then
        error "Cannot determine OS version"
        exit 1
    fi
    
    source /etc/os-release
    if [[ "$ID" != "ubuntu" && "$ID" != "debian" ]]; then
        warn "This script is designed for Ubuntu/Debian systems"
        warn "Proceeding anyway, but some commands may fail"
    fi
    
    # Check available memory
    local mem_gb=$(free -g | awk '/^Mem:/{print $2}')
    if [[ $mem_gb -lt 2 ]]; then
        warn "Recommended minimum 2GB RAM, found ${mem_gb}GB"
    fi
    
    # Check available disk space
    local disk_gb=$(df -BG / | awk 'NR==2{print $4}' | sed 's/G//')
    if [[ $disk_gb -lt 20 ]]; then
        warn "Recommended minimum 20GB disk space, found ${disk_gb}GB"
    fi
    
    success "System requirements check completed"
}

# Install Docker
install_docker() {
    info "Installing Docker..."
    
    if command -v docker &> /dev/null; then
        info "Docker is already installed"
        return
    fi
    
    # Update package index
    sudo apt update
    
    # Install prerequisites
    sudo apt install -y apt-transport-https ca-certificates curl gnupg lsb-release
    
    # Add Docker's official GPG key
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
    
    # Add Docker repository
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    
    # Install Docker
    sudo apt update
    sudo apt install -y docker-ce docker-ce-cli containerd.io
    
    # Add user to docker group
    sudo usermod -aG docker $USER
    
    # Install Docker Compose
    sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    sudo chmod +x /usr/local/bin/docker-compose
    
    success "Docker installed successfully"
    info "Please logout and login again to apply docker group changes"
}

# Install Kubernetes
install_kubernetes() {
    info "Installing Kubernetes..."
    
    if command -v kubectl &> /dev/null; then
        info "Kubernetes is already installed"
        return
    fi
    
    # Update package index
    sudo apt update
    
    # Install prerequisites
    sudo apt install -y apt-transport-https ca-certificates curl
    
    # Add Kubernetes GPG key
    sudo curl -fsSLo /usr/share/keyrings/kubernetes-archive-keyring.gpg https://packages.cloud.google.com/apt/doc/apt-key.gpg
    
    # Add Kubernetes repository
    echo "deb [signed-by=/usr/share/keyrings/kubernetes-archive-keyring.gpg] https://apt.kubernetes.io/ kubernetes-xenial main" | sudo tee /etc/apt/sources.list.d/kubernetes.list
    
    # Install Kubernetes
    sudo apt update
    sudo apt install -y kubelet kubeadm kubectl
    sudo apt-mark hold kubelet kubeadm kubectl
    
    success "Kubernetes installed successfully"
}

# Install system dependencies
install_dependencies() {
    info "Installing system dependencies..."
    
    sudo apt update
    sudo apt install -y git curl wget unzip software-properties-common
    
    success "System dependencies installed"
}

# Clone repository
clone_repository() {
    info "Cloning ExpoScholar repository..."
    
    if [[ -d "exposcholar" ]]; then
        warn "Repository already exists, updating..."
        cd exposcholar
        git pull
        cd ..
    else
        git clone https://github.com/your-username/exposcholar.git
    fi
    
    cd exposcholar
    chmod +x setup
    
    success "Repository cloned successfully"
}

# Generate configuration
generate_config() {
    info "Generating configuration..."
    
    # Generate database password if not provided
    if [[ -z "$DB_PASSWORD" ]]; then
        DB_PASSWORD=$(openssl rand -base64 32)
        info "Generated database password: $DB_PASSWORD"
    fi
    
    # Generate secret key if not provided
    if [[ -z "$SECRET_KEY" ]]; then
        SECRET_KEY=$(openssl rand -base64 50)
        info "Generated secret key"
    fi
    
    # Set allowed hosts
    if [[ -z "$ALLOWED_HOSTS" ]]; then
        if [[ -n "$DOMAIN_NAME" ]]; then
            ALLOWED_HOSTS="$DOMAIN_NAME,www.$DOMAIN_NAME"
        else
            ALLOWED_HOSTS="localhost,127.0.0.1"
        fi
    fi
    
    # Create environment file
    cat > server/.env << EOF
# Database
DATABASE_URL=postgresql://exposcholar:${DB_PASSWORD}@db:5432/exposcholar

# Redis
REDIS_URL=redis://redis:6379/0

# Django
SECRET_KEY=${SECRET_KEY}
DEBUG=0
ALLOWED_HOSTS=${ALLOWED_HOSTS}

# Email (configure as needed)
EMAIL_HOST=smtp.gmail.com
EMAIL_PORT=587
EMAIL_HOST_USER=
EMAIL_HOST_PASSWORD=

# Payment (configure as needed)
STRIPE_PUBLISHABLE_KEY=
STRIPE_SECRET_KEY=
PAYPAL_CLIENT_ID=
PAYPAL_CLIENT_SECRET=
EOF
    
    success "Configuration generated"
}

# Deploy with Docker Compose
deploy_docker_compose() {
    info "Deploying with Docker Compose..."
    
    # Start services
    docker-compose up -d
    
    # Wait for services to be ready
    info "Waiting for services to start..."
    sleep 30
    
    # Run initial setup
    info "Running initial setup..."
    docker-compose exec server python manage.py migrate
    docker-compose exec server python manage.py collectstatic --noinput
    
    success "Docker Compose deployment completed"
}

# Deploy with Kubernetes
deploy_kubernetes() {
    info "Deploying with Kubernetes..."
    
    # Initialize cluster if not already done
    if ! kubectl cluster-info &> /dev/null; then
        info "Initializing Kubernetes cluster..."
        sudo kubeadm init --pod-network-cidr=10.244.0.0/16
        
        # Setup kubectl
        mkdir -p $HOME/.kube
        sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
        sudo chown $(id -u):$(id -g) $HOME/.kube/config
        
        # Install CNI
        kubectl apply -f https://raw.githubusercontent.com/coreos/flannel/master/Documentation/kube-flannel.yml
    fi
    
    # Deploy infrastructure
    ./setup infrastructure
    ./setup monitoring
    ./setup security
    ./setup backup
    
    success "Kubernetes deployment completed"
}

# Deploy manually
deploy_manual() {
    info "Deploying manually..."
    
    # Install Python 3.11
    sudo add-apt-repository ppa:deadsnakes/ppa -y
    sudo apt update
    sudo apt install -y python3.11 python3.11-venv python3.11-dev
    
    # Install PostgreSQL
    sudo apt install -y postgresql postgresql-contrib
    
    # Install Redis
    sudo apt install -y redis-server
    
    # Install Nginx
    sudo apt install -y nginx
    
    # Install other dependencies
    sudo apt install -y build-essential libpq-dev
    
    # Setup database
    sudo -u postgres psql -c "CREATE DATABASE exposcholar;"
    sudo -u postgres psql -c "CREATE USER exposcholar WITH PASSWORD '${DB_PASSWORD}';"
    sudo -u postgres psql -c "GRANT ALL PRIVILEGES ON DATABASE exposcholar TO exposcholar;"
    
    # Setup application
    cd server
    python3.11 -m venv .venv
    source .venv/bin/activate
    pip install -r requirements/production.txt
    
    # Run migrations
    python manage.py migrate
    python manage.py collectstatic --noinput
    
    success "Manual deployment completed"
}

# Setup SSL certificate
setup_ssl() {
    if [[ -z "$DOMAIN_NAME" || -z "$EMAIL" ]]; then
        warn "Domain name or email not provided, skipping SSL setup"
        return
    fi
    
    info "Setting up SSL certificate..."
    
    # Install Certbot
    sudo apt install -y certbot python3-certbot-nginx
    
    # Get SSL certificate
    sudo certbot --nginx -d "$DOMAIN_NAME" -d "www.$DOMAIN_NAME" --email "$EMAIL" --agree-tos --non-interactive
    
    success "SSL certificate setup completed"
}

# Setup firewall
setup_firewall() {
    info "Setting up firewall..."
    
    # Install UFW
    sudo apt install -y ufw
    
    # Configure firewall
    sudo ufw default deny incoming
    sudo ufw default allow outgoing
    sudo ufw allow ssh
    sudo ufw allow 80/tcp
    sudo ufw allow 443/tcp
    sudo ufw --force enable
    
    success "Firewall configured"
}

# Setup monitoring
setup_monitoring() {
    info "Setting up basic monitoring..."
    
    # Install monitoring tools
    sudo apt install -y htop iotop nethogs
    
    # Create log rotation
    sudo tee /etc/logrotate.d/exposcholar > /dev/null << EOF
/var/log/exposcholar/*.log {
    daily
    missingok
    rotate 30
    compress
    delaycompress
    notifempty
    create 644 www-data www-data
}
EOF
    
    success "Basic monitoring setup completed"
}

# Main deployment function
main() {
    info "Starting ExpoScholar VPS deployment..."
    info "Deployment type: $DEPLOYMENT_TYPE"
    
    # Check prerequisites
    check_root
    check_system
    
    # Install dependencies
    install_dependencies
    
    # Install deployment-specific tools
    case "$DEPLOYMENT_TYPE" in
        "docker-compose")
            install_docker
            ;;
        "kubernetes")
            install_kubernetes
            ;;
        "manual")
            # Dependencies will be installed in deploy_manual
            ;;
        *)
            error "Invalid deployment type: $DEPLOYMENT_TYPE"
            exit 1
            ;;
    esac
    
    # Clone repository
    clone_repository
    
    # Generate configuration
    generate_config
    
    # Deploy based on type
    case "$DEPLOYMENT_TYPE" in
        "docker-compose")
            deploy_docker_compose
            ;;
        "kubernetes")
            deploy_kubernetes
            ;;
        "manual")
            deploy_manual
            ;;
    esac
    
    # Setup additional components
    setup_firewall
    setup_monitoring
    
    if [[ "$DEPLOYMENT_TYPE" == "docker-compose" || "$DEPLOYMENT_TYPE" == "manual" ]]; then
        setup_ssl
    fi
    
    success "Deployment completed successfully!"
    
    # Show next steps
    info "Next steps:"
    info "1. Create a superuser: docker-compose exec server python manage.py createsuperuser"
    info "2. Access the application at: http://${DOMAIN_NAME:-localhost}"
    info "3. Check logs: docker-compose logs -f"
    info "4. Monitor resources: htop"
    
    if [[ -n "$DB_PASSWORD" ]]; then
        info "Database password: $DB_PASSWORD"
    fi
}

# Run main function
main "$@"
