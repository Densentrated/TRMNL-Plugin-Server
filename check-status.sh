#!/bin/bash

# Chan's Terminal Server - Deployment Status Check Script
# This script provides comprehensive health checking and status monitoring

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
DEFAULT_HOST="localhost"
DEFAULT_PORT="10802"
TIMEOUT=10

# Function to print colored output
print_status() {
    local status=$1
    local message=$2
    case $status in
        "OK"|"PASS")
            echo -e "${GREEN}✅ $message${NC}"
            ;;
        "WARN"|"WARNING")
            echo -e "${YELLOW}⚠️  $message${NC}"
            ;;
        "FAIL"|"ERROR")
            echo -e "${RED}❌ $message${NC}"
            ;;
        "INFO")
            echo -e "${BLUE}ℹ️  $message${NC}"
            ;;
        "HEADER")
            echo -e "${PURPLE}🔍 $message${NC}"
            ;;
        *)
            echo -e "${CYAN}📋 $message${NC}"
            ;;
    esac
}

# Function to show usage
show_usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -h, --host HOST        Server hostname or IP (default: localhost)"
    echo "  -p, --port PORT        Server port (default: 10802)"
    echo "  -t, --timeout SECONDS  Request timeout (default: 10)"
    echo "  -v, --verbose          Enable verbose output"
    echo "  -j, --json             Output results in JSON format"
    echo "  --help                 Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0                                    # Check localhost:10802"
    echo "  $0 -h myserver.com -p 8080          # Check custom host/port"
    echo "  $0 --json                           # JSON output for monitoring"
    echo "  $0 --verbose                        # Detailed output"
}

# Function to check if a command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to check container status
check_containers() {
    print_status "HEADER" "Container Status"

    if command_exists podman; then
        local containers=$(podman ps --filter "name=chans_trmnl_server" --format "{{.Names}}" 2>/dev/null || true)
        if [ -n "$containers" ]; then
            print_status "OK" "Containers running: $containers"
            if [ "$VERBOSE" = true ]; then
                echo ""
                podman ps --filter "name=chans_trmnl_server" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}\t{{.Created}}"
                echo ""
            fi
            return 0
        else
            print_status "WARN" "No containers found with name 'chans_trmnl_server'"
            return 1
        fi
    elif command_exists docker; then
        local containers=$(docker ps --filter "name=chans_trmnl_server" --format "{{.Names}}" 2>/dev/null || true)
        if [ -n "$containers" ]; then
            print_status "OK" "Containers running: $containers"
            if [ "$VERBOSE" = true ]; then
                echo ""
                docker ps --filter "name=chans_trmnl_server" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}\t{{.CreatedAt}}"
                echo ""
            fi
            return 0
        else
            print_status "WARN" "No containers found with name 'chans_trmnl_server'"
            return 1
        fi
    else
        print_status "INFO" "Neither podman nor docker found - checking service directly"
        return 2
    fi
}

# Function to check network connectivity
check_network() {
    print_status "HEADER" "Network Connectivity"

    # Check if port is listening
    if command_exists netstat; then
        if netstat -tlnp 2>/dev/null | grep -q ":$PORT "; then
            print_status "OK" "Port $PORT is listening"
        else
            print_status "WARN" "Port $PORT not found in listening ports"
        fi
    elif command_exists ss; then
        if ss -tlnp 2>/dev/null | grep -q ":$PORT "; then
            print_status "OK" "Port $PORT is listening"
        else
            print_status "WARN" "Port $PORT not found in listening ports"
        fi
    fi

    # Check basic connectivity
    if command_exists nc; then
        if nc -z "$HOST" "$PORT" 2>/dev/null; then
            print_status "OK" "TCP connection to $HOST:$PORT successful"
        else
            print_status "FAIL" "Cannot connect to $HOST:$PORT"
            return 1
        fi
    elif command_exists telnet; then
        if timeout 3 telnet "$HOST" "$PORT" </dev/null >/dev/null 2>&1; then
            print_status "OK" "TCP connection to $HOST:$PORT successful"
        else
            print_status "FAIL" "Cannot connect to $HOST:$PORT"
            return 1
        fi
    fi
}

# Function to check HTTP health endpoint
check_health_endpoint() {
    print_status "HEADER" "Health Endpoint"

    local url="http://$HOST:$PORT/health"
    local response
    local http_code

    if command_exists curl; then
        response=$(curl -s --max-time "$TIMEOUT" -w "HTTPSTATUS:%{http_code}" "$url" 2>/dev/null || echo "HTTPSTATUS:000")
        http_code=$(echo "$response" | grep -o "HTTPSTATUS:[0-9]*" | cut -d: -f2)
        response=$(echo "$response" | sed 's/HTTPSTATUS:[0-9]*$//')

        if [ "$http_code" = "200" ]; then
            print_status "OK" "Health endpoint responding (HTTP $http_code)"
            if [ "$VERBOSE" = true ]; then
                echo "Response: $response"
            fi
        else
            print_status "FAIL" "Health endpoint failed (HTTP $http_code)"
            return 1
        fi
    elif command_exists wget; then
        if response=$(wget -q --timeout="$TIMEOUT" -O- "$url" 2>/dev/null); then
            print_status "OK" "Health endpoint responding"
            if [ "$VERBOSE" = true ]; then
                echo "Response: $response"
            fi
        else
            print_status "FAIL" "Health endpoint not responding"
            return 1
        fi
    else
        print_status "WARN" "No HTTP client available (curl/wget)"
        return 2
    fi
}

# Function to check Vietnamese learning endpoint
check_viet_endpoint() {
    print_status "HEADER" "Vietnamese Learning Endpoint"

    local url="http://$HOST:$PORT/viet-learn-lang"
    local response
    local http_code

    if command_exists curl; then
        response=$(curl -s --max-time "$TIMEOUT" -w "HTTPSTATUS:%{http_code}" "$url" 2>/dev/null || echo "HTTPSTATUS:000")
        http_code=$(echo "$response" | grep -o "HTTPSTATUS:[0-9]*" | cut -d: -f2)
        response=$(echo "$response" | sed 's/HTTPSTATUS:[0-9]*$//')

        if [ "$http_code" = "200" ]; then
            print_status "OK" "Vietnamese learning endpoint responding (HTTP $http_code)"

            # Validate JSON response
            if command_exists jq; then
                if echo "$response" | jq . >/dev/null 2>&1; then
                    print_status "OK" "Valid JSON response received"

                    # Check required fields
                    local word=$(echo "$response" | jq -r '.word // empty')
                    local translation=$(echo "$response" | jq -r '."word-translated" // empty')

                    if [ -n "$word" ] && [ -n "$translation" ]; then
                        print_status "OK" "Required fields present: word='$word', translation='$translation'"
                    else
                        print_status "WARN" "Some required fields missing in response"
                    fi

                    if [ "$VERBOSE" = true ]; then
                        echo "Full response:"
                        echo "$response" | jq .
                    fi
                else
                    print_status "WARN" "Invalid JSON response"
                fi
            else
                if [ "$VERBOSE" = true ]; then
                    echo "Response: $response"
                fi
            fi
        else
            print_status "FAIL" "Vietnamese learning endpoint failed (HTTP $http_code)"
            return 1
        fi
    else
        print_status "WARN" "No HTTP client available for endpoint testing"
        return 2
    fi
}

# Function to check metrics endpoint
check_metrics_endpoint() {
    print_status "HEADER" "Metrics Endpoint"

    local url="http://$HOST:$PORT/metrics"
    local response
    local http_code

    if command_exists curl; then
        response=$(curl -s --max-time "$TIMEOUT" -w "HTTPSTATUS:%{http_code}" "$url" 2>/dev/null || echo "HTTPSTATUS:000")
        http_code=$(echo "$response" | grep -o "HTTPSTATUS:[0-9]*" | cut -d: -f2)
        response=$(echo "$response" | sed 's/HTTPSTATUS:[0-9]*$//')

        if [ "$http_code" = "200" ]; then
            print_status "OK" "Metrics endpoint responding (HTTP $http_code)"

            # Check for Prometheus format
            if echo "$response" | grep -q "^# HELP\|^# TYPE\|^[a-zA-Z]"; then
                print_status "OK" "Prometheus metrics format detected"
                local metric_count=$(echo "$response" | grep -c "^[a-zA-Z]" || echo "0")
                print_status "INFO" "Found $metric_count metrics"
            else
                print_status "WARN" "Response doesn't appear to be Prometheus format"
            fi

            if [ "$VERBOSE" = true ]; then
                echo "Sample metrics:"
                echo "$response" | head -10
            fi
        else
            print_status "FAIL" "Metrics endpoint failed (HTTP $http_code)"
            return 1
        fi
    else
        print_status "WARN" "No HTTP client available for metrics testing"
        return 2
    fi
}

# Function to check system resources
check_system_resources() {
    print_status "HEADER" "System Resources"

    # Check disk space
    if command_exists df; then
        local disk_usage=$(df -h . | awk 'NR==2 {print $5}' | sed 's/%//')
        if [ "$disk_usage" -lt 90 ]; then
            print_status "OK" "Disk usage: ${disk_usage}%"
        elif [ "$disk_usage" -lt 95 ]; then
            print_status "WARN" "Disk usage high: ${disk_usage}%"
        else
            print_status "FAIL" "Disk usage critical: ${disk_usage}%"
        fi
    fi

    # Check memory if available
    if command_exists free; then
        local mem_usage=$(free | awk 'NR==2{printf "%.0f", $3*100/$2}')
        if [ "$mem_usage" -lt 80 ]; then
            print_status "OK" "Memory usage: ${mem_usage}%"
        elif [ "$mem_usage" -lt 90 ]; then
            print_status "WARN" "Memory usage high: ${mem_usage}%"
        else
            print_status "FAIL" "Memory usage critical: ${mem_usage}%"
        fi
    fi

    # Check load average if available
    if command_exists uptime; then
        local load=$(uptime | awk -F'load average:' '{print $2}' | awk '{print $1}' | sed 's/,//')
        print_status "INFO" "Load average: $load"
    fi
}

# Function to output JSON results
output_json() {
    local overall_status=$1
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

    cat << EOF
{
  "timestamp": "$timestamp",
  "host": "$HOST",
  "port": $PORT,
  "overall_status": "$overall_status",
  "checks": {
    "containers": $([ "$container_status" = "0" ] && echo "true" || echo "false"),
    "network": $([ "$network_status" = "0" ] && echo "true" || echo "false"),
    "health_endpoint": $([ "$health_status" = "0" ] && echo "true" || echo "false"),
    "viet_endpoint": $([ "$viet_status" = "0" ] && echo "true" || echo "false"),
    "metrics_endpoint": $([ "$metrics_status" = "0" ] && echo "true" || echo "false")
  },
  "endpoints": {
    "health": "http://$HOST:$PORT/health",
    "vietnamese_learning": "http://$HOST:$PORT/viet-learn-lang",
    "metrics": "http://$HOST:$PORT/metrics"
  }
}
EOF
}

# Main execution
main() {
    # Parse command line arguments
    HOST="$DEFAULT_HOST"
    PORT="$DEFAULT_PORT"
    VERBOSE=false
    JSON_OUTPUT=false

    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--host)
                HOST="$2"
                shift 2
                ;;
            -p|--port)
                PORT="$2"
                shift 2
                ;;
            -t|--timeout)
                TIMEOUT="$2"
                shift 2
                ;;
            -v|--verbose)
                VERBOSE=true
                shift
                ;;
            -j|--json)
                JSON_OUTPUT=true
                shift
                ;;
            --help)
                show_usage
                exit 0
                ;;
            *)
                echo "Unknown option: $1"
                show_usage
                exit 1
                ;;
        esac
    done

    if [ "$JSON_OUTPUT" = false ]; then
        echo "🔍 Chan's Terminal Server - Status Check"
        echo "========================================"
        echo "Target: $HOST:$PORT"
        echo "Timeout: ${TIMEOUT}s"
        echo ""
    fi

    # Run all checks
    container_status=0
    network_status=0
    health_status=0
    viet_status=0
    metrics_status=0

    if [ "$JSON_OUTPUT" = false ]; then
        check_containers || container_status=$?
        echo ""

        check_network || network_status=$?
        echo ""

        check_health_endpoint || health_status=$?
        echo ""

        check_viet_endpoint || viet_status=$?
        echo ""

        check_metrics_endpoint || metrics_status=$?
        echo ""

        check_system_resources
        echo ""
    else
        check_containers >/dev/null 2>&1 || container_status=$?
        check_network >/dev/null 2>&1 || network_status=$?
        check_health_endpoint >/dev/null 2>&1 || health_status=$?
        check_viet_endpoint >/dev/null 2>&1 || viet_status=$?
        check_metrics_endpoint >/dev/null 2>&1 || metrics_status=$?
    fi

    # Determine overall status
    if [ "$health_status" = "0" ] && [ "$viet_status" = "0" ]; then
        overall_status="healthy"
        exit_code=0
    elif [ "$health_status" = "0" ] || [ "$viet_status" = "0" ]; then
        overall_status="degraded"
        exit_code=1
    else
        overall_status="unhealthy"
        exit_code=2
    fi

    if [ "$JSON_OUTPUT" = true ]; then
        output_json "$overall_status"
    else
        echo "========================================"
        case $overall_status in
            "healthy")
                print_status "OK" "Overall Status: HEALTHY - All core services operational"
                ;;
            "degraded")
                print_status "WARN" "Overall Status: DEGRADED - Some services may be impacted"
                ;;
            "unhealthy")
                print_status "FAIL" "Overall Status: UNHEALTHY - Core services not responding"
                ;;
        esac
        echo ""
        echo "📊 Quick Access URLs:"
        echo "   Health: http://$HOST:$PORT/health"
        echo "   Vietnamese Learning: http://$HOST:$PORT/viet-learn-lang"
        echo "   Metrics: http://$HOST:$PORT/metrics"
    fi

    exit $exit_code
}

# Run main function
main "$@"
