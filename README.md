# chans-trmnl-server

A simple Gin-gonic server with Prometheus metrics support.

## Features

- `/metrics` - Prometheus metrics endpoint with request tracking
- `/test` - Test endpoint returning JSON response

## Requirements

- Go 1.23+
- Podman (for containerized deployment)
- podman-compose (for easy container management)

## Local Development

### Run with Go

```bash
go run main.go
```

The server will start on `http://localhost:10802`

### Build

```bash
go build
```

## Container Deployment

### Using podman-compose

#### Run in Production Mode
```bash
podman-compose up -d prod
```
Server available at: `http://localhost:10802`

#### Run in Development Mode
```bash
podman-compose up -d dev
```
Server available at: `http://localhost:10802`

#### Run Both Containers
```bash
podman-compose up -d
```
- Production: `http://localhost:10802`
- Development: `http://localhost:10802`

**Note:** You can only run prod OR dev at a time since they both use port 10802.

#### View Logs
```bash
# Production logs
podman-compose logs -f prod

# Development logs
podman-compose logs -f dev
```

#### Stop Containers
```bash
# Stop all
podman-compose down

# Stop specific service
podman-compose stop prod
podman-compose stop dev
```

#### Rebuild and Restart
```bash
podman-compose up -d --build
```

### Using Podman Directly

#### Build Image
```bash
podman build -t chans-trmnl-server .
```

#### Run Production
```bash
podman run -d --name chans-trmnl-server-prod -p 10802:10802 chans-trmnl-server
```

#### Run Development
```bash
podman run -d --name chans-trmnl-server-dev -p 10802:10802 -e GIN_MODE=debug chans-trmnl-server
```

## API Endpoints

### GET /test
Returns a JSON test message.

**Response:**
```json
{
  "message": "I work!"
}
```

### GET /metrics
Returns Prometheus metrics including custom request counters.

## Project Structure

```
.
├── Dockerfile              # Container build configuration
├── podman-compose.yml      # Podman compose configuration
├── main.go                 # Application entry point
├── go.mod                  # Go module dependencies
├── go.sum                  # Go module checksums
└── routes/                 # Route handlers
    ├── routes.go           # Route registration
    ├── metrics.go          # Metrics endpoint
    └── test.go             # Test endpoint
```

## Configuration

### Environment Variables

- `GIN_MODE` - Set to `release` for production or `debug` for development (default: `release`)
- Server runs on port `10802` inside the container

### Ports

- Both Production and Development: `10802`
- **Note:** Only one container can run at a time since they share the same port

## Metrics

The server tracks the following Prometheus metrics:

- `myapp_requests_total` - Total number of requests by method and endpoint
- Standard Go runtime metrics
- Standard Prometheus metrics