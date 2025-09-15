# Chan's Terminal Server

A robust Actix Web server providing Vietnamese language learning content with automatic daily word rotation, containerized deployment, and Prometheus metrics.

# NOTE: README IS OUT OF DATE

## 🚀 Features

- **Daily Vietnamese Learning**: Automatically rotates through Vietnamese words and sentences based on the current day (refreshed every 5 minutes)
- **High Performance**: Built with Actix Web framework for high-performance HTTP server
- **Containerized**: Full Docker/Podman support with optimized multi-stage builds
- **Metrics**: Prometheus metrics endpoint for monitoring
- **Error Resilience**: Comprehensive error handling with graceful fallbacks
- **Hot Reload**: Development mode with automatic code reloading

## 📁 Project Structure

```
src/
├── main.rs                          # Server setup and configuration
├── lib.rs                           # Library exports
├── routes/
│   ├── mod.rs                       # Routes module declaration
│   └── viet_lang_learn/
│       ├── mod.rs                   # Vietnamese learning module
│       └── viet_learn_lang_handler.rs  # Main endpoint handler
├── tasks/
│   ├── mod.rs                       # Background tasks module
│   └── poller.rs                    # Cache update poller
├── util/
│   ├── mod.rs                       # Utilities module
│   └── csv_reader.rs                # CSV data reader with error handling
├── storage/
│   └── viet_lang_learn.csv          # Vietnamese learning data (1000+ entries)
└── metrics/                         # Prometheus metrics (if any custom metrics)
```

## 🛠️ Prerequisites

- **Rust** (latest stable version) for local development
- **Podman** or **Docker** for containerized deployment
- **podman-compose** or **docker-compose** for easy orchestration

## 🚀 Quick Start

### Using Podman/Docker (Recommended)

1. **Clone and navigate to the project:**
   ```bash
   git clone <repository-url>
   cd chans_trmnl_server
   ```

2. **Start development server:**
   ```bash
   ./run.sh dev
   ```

3. **Or start production server:**
   ```bash
   ./run.sh prod
   ```

### Manual Rust Development

1. **Install dependencies and run:**
   ```bash
   cargo build
   cargo run
   ```

## 🐳 Container Deployment

### Available Profiles

- **`dev`**: Development mode with hot reload and volume mounting
- **`prod`**: Production mode with data directory mounting
- **`prod-embedded`**: Production mode with data embedded in container

### Using the Run Script

```bash
# Development with hot reload
./run.sh dev

# Production with mounted data
./run.sh prod

# Production with embedded data
./run.sh prod-embedded

# View logs
./run.sh logs

# Stop containers
./run.sh stop

# Clean up everything
./run.sh clean
```

### Manual Podman Commands

```bash
# Development
podman-compose --profile dev up -d

# Production
podman-compose --profile prod up -d

# View logs
podman-compose logs -f

# Stop
podman-compose down
```

## 🚀 Automated Deployment

### CI/CD Workflow

The project includes automated deployment workflows for both **Gitea** and **GitHub Actions**:

- **Automatic deployment** on push to main/master branch
- **Manual deployment** via workflow dispatch
- **Comprehensive testing** before deployment
- **Health verification** after deployment
- **Automatic rollback** capabilities

### Quick Setup

1. **Configure deployment secrets** in your repository:
   - `SSH_PRIVATE_KEY`: SSH private key for server access
   - `SERVER_ADDRESS`: Target server hostname/IP
   - `SERVER_USERNAME`: SSH username
   - `DEPLOY_DIRECTORY`: Deployment directory path

2. **Prepare your server**:
   ```bash
   # Install Podman and podman-compose
   sudo apt update && sudo apt install -y podman
   pip3 install --user podman-compose
   ```

3. **Deploy automatically**:
   - Push to main/master branch, or
   - Use "Run workflow" button in Actions tab

### Manual Workflow Trigger

1. Go to **Actions** → **Deploy to Production Server**
2. Click **Run workflow**
3. Choose deployment profile:
   - `prod`: Production with mounted data directory
   - `prod-embedded`: Production with data embedded in container

### Deployment Monitoring

```bash
# Check deployment status
./check-status.sh

# Monitor in real-time
./check-status.sh --verbose

# Get JSON status for monitoring systems
./check-status.sh --json
```

For detailed deployment setup, see [DEPLOYMENT.md](DEPLOYMENT.md).

## 🌐 API Endpoints

### Health Check
- **GET** `/health`
- Returns server health status

### Vietnamese Learning
- **GET** `/viet-learn-lang`
- Returns daily Vietnamese word with translations and example sentences

**Response Example:**
```json
{
  "word": "như",
  "word-translated": "as",
  "sentence": "Cô ấy đẹp như hoa.",
  "sentence-translated": "She is beautiful as a flower.",
  "endpoint": "viet-learn-lang",
  "status": "active"
}
```

### Metrics
- **GET** `/metrics`
- Prometheus metrics for monitoring

## ⚙️ Configuration

### Environment Variables

| Variable | Description | Default | Example |
|----------|-------------|---------|---------|
| `HOST` | Server bind address | `127.0.0.1` | `0.0.0.0` |
| `PORT` | Server port | `8080` | `10802` |
| `DATA_DIR` | CSV data directory path | `/app/data` | `./src/storage` |
| `RUST_LOG` | Logging level | `info` | `debug` |
| `ACTIX_ENV` | Environment mode | `production` | `development` |

### Configuration Files

- **`.env`**: Environment variables (created from `.env.example`)
- **`compose.yaml`**: Container orchestration configuration
- **`Dockerfile`**: Multi-stage container build definition

## 🔧 Development

### Local Development Setup

1. **Set up environment:**
   ```bash
   cp .env.example .env
   # Edit .env with your settings
   ```

2. **Validate CSV data:**
   ```bash
   # The server automatically validates on startup
   cargo run
   ```

3. **Development with hot reload:**
   ```bash
   cargo install cargo-watch
   cargo watch -x run
   ```

### Testing

```bash
# Check compilation
cargo check

# Run tests
cargo test

# Format code
cargo fmt

# Lint code
cargo clippy
```

### How It Works

1. **Startup**: Server validates CSV data file and initializes cache
2. **Background Poller**: Updates cache every 5 minutes to refresh current day's word
3. **Daily Rotation**: Word selection based on `current_day % total_rows` (changes once per day)
4. **Error Handling**: Falls back to default content if CSV issues occur
5. **Graceful Shutdown**: Properly terminates background tasks

## 🐛 Troubleshooting

### Common Issues

#### "CSV file not found"
```bash
# Check DATA_DIR environment variable
echo $DATA_DIR

# Verify file exists
ls -la src/storage/viet_lang_learn.csv

# For containers, check volume mounting
podman volume inspect chans_trmnl_server_cargo-cache
```

#### "Server won't start"
```bash
# Check if port is already in use
netstat -tulpn | grep :8080

# Verify container logs
./run.sh logs

# Test CSV validation
DATA_DIR=./src/storage cargo run
```

#### "Permission denied in container"
```bash
# Check file ownership
ls -la src/storage/

# Fix permissions
chmod 644 src/storage/viet_lang_learn.csv

# Rebuild container
./run.sh clean
./run.sh prod
```

### Development Issues

#### Hot reload not working
```bash
# Ensure volume is properly mounted
podman-compose --profile dev down
podman-compose --profile dev up -d

# Check container filesystem
podman exec -it chans_trmnl_server_dev ls -la /app
```

#### Out of memory
```bash
# Check container resources
podman stats

# Increase memory limits in compose.yaml if needed
```

### Data Issues

#### CSV parsing errors
```bash
# Validate CSV format
head -5 src/storage/viet_lang_learn.csv

# Check for proper encoding
file src/storage/viet_lang_learn.csv

# Verify column count
awk -F',' '{print NF}' src/storage/viet_lang_learn.csv | head -5
```

## 🔍 Monitoring

### Metrics Access
- Visit `http://localhost:10802/metrics` for Prometheus metrics
- Monitor container logs with `./run.sh logs`
- Check health with `curl http://localhost:10802/health`

### Log Messages
- `[poller]`: Background cache update messages
- `[csv_reader]`: Data file access and validation
- `🚀`, `✅`, `⚠️`, `❌`: Server lifecycle and status

## 🏗️ Architecture

### Container Strategy
1. **Multi-stage builds** for optimized production images
2. **Volume mounting** for development flexibility
3. **Data embedding** for production deployment
4. **Non-root user** for security

### Error Resilience
1. **CSV validation** on startup
2. **Graceful fallbacks** for missing data
3. **Bounds checking** for array access
4. **Comprehensive logging** for debugging

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test with `./run.sh dev`
5. Submit a pull request

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

---

## 📚 Additional Documentation

- **[DEPLOYMENT.md](DEPLOYMENT.md)**: Complete deployment guide with CI/CD setup
- **[run.sh](run.sh)**: Deployment script with multiple environment support
- **[check-status.sh](check-status.sh)**: Health monitoring and status checking

## 🔗 Quick Access URLs

**Default URLs (adjust host/port as needed):**
- **Health Check**: http://localhost:10802/health
- **Vietnamese Learning**: http://localhost:10802/viet-learn-lang
- **Prometheus Metrics**: http://localhost:10802/metrics

**Deployment Workflow Files:**
- **Gitea**: `.gitea/workflows/deploy.yml`
- **GitHub**: `.github/workflows/deploy.yml`
