#!/bin/bash

# Chan's Terminal Server - Podman Run Script
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default values
PROFILE="dev"
COMPOSE_FILE="compose.yaml"
PODMAN_CMD="podman"

# Function to print colored output
print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Function to show usage
show_usage() {
    echo "Usage: $0 [COMMAND] [OPTIONS]"
    echo ""
    echo "Commands:"
    echo "  dev                 Start development server with hot reload"
    echo "  prod                Start production server (mounts data directory)"
    echo "  prod-embedded       Start production server (data embedded in image)"
    echo "  stop                Stop all containers"
    echo "  logs                Show container logs"
    echo "  clean               Stop containers and remove images"
    echo "  build               Build containers without starting"
    echo ""
    echo "Options:"
    echo "  -h, --help         Show this help message"
    echo "  -v, --verbose      Enable verbose output"
    echo ""
    echo "Examples:"
    echo "  $0 dev             # Start development server"
    echo "  $0 prod            # Start production server"
    echo "  $0 logs            # View logs"
    echo "  $0 stop            # Stop all containers"
}

# Function to check if podman-compose is available
check_podman_compose() {
    if command -v podman-compose &> /dev/null; then
        PODMAN_CMD="podman-compose"
        print_info "Using podman-compose"
    elif command -v docker-compose &> /dev/null; then
        PODMAN_CMD="docker-compose"
        print_warning "Using docker-compose (consider installing podman-compose)"
    else
        print_error "Neither podman-compose nor docker-compose found"
        echo "Please install podman-compose:"
        echo "  pip install podman-compose"
        exit 1
    fi
}

# Function to validate data directory
validate_data_dir() {
    if [ ! -f "src/storage/viet_lang_learn.csv" ]; then
        print_error "CSV data file not found at src/storage/viet_lang_learn.csv"
        echo "Please ensure the data file exists before running the server."
        exit 1
    fi
    print_success "Data file found"
}

# Function to create .env file if it doesn't exist
setup_env() {
    if [ ! -f ".env" ]; then
        print_info "Creating .env file from example"
        cp .env.example .env
        print_success ".env file created - edit it if needed"
    fi
}

# Function to build containers
build_containers() {
    local profile=$1
    print_info "Building containers for profile: $profile"
    $PODMAN_CMD --podman-run-args="--cgroup-parent=''" --profile $profile build
    print_success "Build completed"
}

# Function to start containers
start_containers() {
    local profile=$1
    print_info "Starting containers with profile: $profile"
    validate_data_dir
    setup_env
    $PODMAN_CMD --podman-run-args="--cgroup-parent=''" --profile $profile up -d
    print_success "Containers started"

    # Show container status
    $PODMAN_CMD --podman-run-args="--cgroup-parent=''" ps

    # Show access information
    echo ""
    print_info "Server Access Information:"
    echo "  🌐 Health Check: http://localhost:10802/health"
    echo "  📚 Vietnamese Learning: http://localhost:10802/viet-learn-lang"
    echo "  📊 Metrics: http://localhost:10802/metrics"

    if [ "$profile" = "dev" ]; then
        echo ""
        print_info "Development mode - file changes will trigger auto-reload"
    fi
}

# Function to show logs
show_logs() {
    local tail_lines=""
    local follow_flag="-f"

    # Check for tail argument in global args
    if [[ "$*" == *"--tail"* ]]; then
        # Extract tail number
        for arg in "$@"; do
            if [[ "$arg" =~ ^[0-9]+$ ]]; then
                tail_lines="--tail $arg"
                follow_flag=""
                break
            fi
        done
    fi

    if [ -n "$tail_lines" ]; then
        print_info "Showing last $arg lines of container logs"
        $PODMAN_CMD --podman-run-args="--cgroup-parent=''" logs $tail_lines
    else
        print_info "Showing container logs (Ctrl+C to exit)"
        $PODMAN_CMD --podman-run-args="--cgroup-parent=''" logs $follow_flag
    fi
}

# Function to stop containers
stop_containers() {
    print_info "Stopping containers"
    $PODMAN_CMD --podman-run-args="--cgroup-parent=''" down
    print_success "Containers stopped"
}

# Function to clean up
clean_containers() {
    print_info "Cleaning up containers and images"
    $PODMAN_CMD --podman-run-args="--cgroup-parent=''" down --rmi all --volumes
    print_success "Cleanup completed"
}

# Parse command line arguments
VERBOSE=false
while [[ $# -gt 0 ]]; do
    case $1 in
        dev)
            PROFILE="dev"
            shift
            ;;
        prod)
            PROFILE="prod"
            shift
            ;;
        prod-embedded)
            PROFILE="prod-embedded"
            shift
            ;;
        stop)
            check_podman_compose
            stop_containers
            exit 0
            ;;
        logs)
            check_podman_compose
            show_logs "$@"
            exit 0
            ;;
        clean)
            check_podman_compose
            clean_containers
            exit 0
            ;;
        build)
            check_podman_compose
            build_containers $PROFILE
            exit 0
            ;;
        -h|--help)
            show_usage
            exit 0
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        *)
            print_error "Unknown command: $1"
            show_usage
            exit 1
            ;;
    esac
done

# Main execution
print_info "Chan's Terminal Server - Podman Runner"
print_info "Profile: $PROFILE"

# Check dependencies
check_podman_compose

# Enable verbose output if requested
if [ "$VERBOSE" = true ]; then
    set -x
fi

# Start the containers
start_containers $PROFILE
