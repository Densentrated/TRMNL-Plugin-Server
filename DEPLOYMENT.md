# Deployment Guide

This guide covers how to deploy Chan's Terminal Server using the automated deployment workflow or manual methods.

## 🚀 Quick Deploy Options

### Option 1: Automated CI/CD Deployment (Recommended)

The project includes automated deployment workflows for both **Gitea** and **GitHub** that will:
- Run tests and validation
- Build and deploy containers
- Verify deployment health
- Provide rollback capabilities

### Option 2: Manual Server Deployment

Use the included `run.sh` script for direct server deployment.

### Option 3: Local Development

Set up the development environment locally with hot reload.

---

## 🔧 Automated Deployment Setup

### Required Secrets

Set up these secrets in your repository settings:

| Secret Name | Description | Example |
|-------------|-------------|---------|
| `SSH_PRIVATE_KEY` | SSH private key for server access | `-----BEGIN OPENSSH PRIVATE KEY-----\n...` |
| `SERVER_ADDRESS` | Server hostname or IP address | `your-server.com` or `192.168.1.100` |
| `SERVER_USERNAME` | SSH username | `ubuntu`, `deploy`, or `root` |
| `DEPLOY_DIRECTORY` | Target deployment directory | `/opt/chans_trmnl_server` |

### Setting Up Secrets

#### For Gitea:
1. Go to your repository
2. Click **Settings** → **Secrets**
3. Add each secret from the table above

#### For GitHub:
1. Go to your repository
2. Click **Settings** → **Secrets and variables** → **Actions**
3. Click **New repository secret**
4. Add each secret from the table above

### SSH Key Setup

1. **Generate SSH key pair** (if you don't have one):
   ```bash
   ssh-keygen -t rsa -b 4096 -C "deployment@yourproject.com"
   ```

2. **Add public key to server**:
   ```bash
   # Copy public key to server
   ssh-copy-id -i ~/.ssh/id_rsa.pub user@your-server.com
   
   # Or manually add to authorized_keys
   cat ~/.ssh/id_rsa.pub | ssh user@your-server.com "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys"
   ```

3. **Add private key to repository secrets**:
   ```bash
   # Copy the entire private key content including headers
   cat ~/.ssh/id_rsa
   ```
   Copy the output (including `-----BEGIN OPENSSH PRIVATE KEY-----` and `-----END OPENSSH PRIVATE KEY-----`) to the `SSH_PRIVATE_KEY` secret.

### Server Prerequisites

Your server needs:
- **Podman** or **Docker** installed
- **podman-compose** or **docker-compose**
- **SSH access** enabled
- **Port 10802** available (or configure different port)

#### Install Podman (Ubuntu/Debian):
```bash
sudo apt update
sudo apt install -y podman
pip3 install --user podman-compose
```

#### Install Podman (RHEL/CentOS):
```bash
sudo dnf install -y podman
pip3 install --user podman-compose
```

---

## 🎯 Deployment Workflow Usage

### Automatic Deployment

Deployment triggers automatically on:
- **Push to main/master branch**
- **Manual workflow dispatch**

### Manual Workflow Trigger

1. Go to **Actions** tab in your repository
2. Select **Deploy to Production Server**
3. Click **Run workflow**
4. Choose options:
   - **Environment**: `prod` (with mounted data) or `prod-embedded` (data in container)
   - **Force rebuild**: Check to rebuild containers from scratch

### Deployment Profiles

| Profile | Description | Use Case |
|---------|-------------|----------|
| `prod` | Production with mounted data directory | Development/testing servers |
| `prod-embedded` | Production with data embedded in container | Production servers |

---

## 🔧 Manual Server Deployment

If you prefer manual deployment or need to troubleshoot:

### 1. Prepare Server

```bash
# Create deployment directory
sudo mkdir -p /opt/chans_trmnl_server
sudo chown $USER:$USER /opt/chans_trmnl_server

# Install dependencies
sudo apt update
sudo apt install -y podman
pip3 install --user podman-compose
```

### 2. Copy Files

```bash
# From your local machine
scp -r . user@your-server.com:/opt/chans_trmnl_server/
```

### 3. Deploy

```bash
# On the server
cd /opt/chans_trmnl_server
chmod +x run.sh

# Deploy production
./run.sh prod

# Or deploy with embedded data
./run.sh prod-embedded
```

---

## 🏠 Local Development

### Prerequisites
- Rust (latest stable)
- Podman or Docker
- podman-compose or docker-compose

### Quick Start

```bash
# Clone repository
git clone <your-repo-url>
cd chans_trmnl_server

# Start development server with hot reload
./run.sh dev

# Access endpoints
curl http://localhost:10802/health
curl http://localhost:10802/viet-learn-lang
```

### Manual Development

```bash
# Without containers
cargo run

# With cargo-watch for hot reload
cargo install cargo-watch
cargo watch -x run
```

---

## 🔍 Monitoring and Troubleshooting

### Check Deployment Status

```bash
# View container status
./run.sh logs

# View specific number of log lines
./run.sh logs --tail 50

# Check container health
curl http://your-server:10802/health
```

### Common Issues

#### 1. SSH Connection Failed
```bash
# Test SSH connection
ssh -o StrictHostKeyChecking=no user@your-server.com "echo 'Connected'"

# Check SSH key format
head -1 ~/.ssh/id_rsa  # Should show: -----BEGIN OPENSSH PRIVATE KEY-----
```

#### 2. Container Build Failed
```bash
# Clean and rebuild
./run.sh clean
./run.sh prod

# Check for disk space
df -h
```

#### 3. Service Not Accessible
```bash
# Check if port is bound
netstat -tlnp | grep :10802

# Check firewall
sudo ufw status
sudo firewall-cmd --list-ports  # RHEL/CentOS
```

#### 4. CSV Data Issues
```bash
# Verify data file
ls -la src/storage/viet_lang_learn.csv

# Check file format
head -5 src/storage/viet_lang_learn.csv
```

### Health Check Endpoints

| Endpoint | Purpose | Expected Response |
|----------|---------|-------------------|
| `/health` | Basic health check | `Server is healthy` |
| `/viet-learn-lang` | Main functionality | JSON with Vietnamese word data |
| `/metrics` | Prometheus metrics | Metrics in Prometheus format |

---

## ⚙️ Configuration

### Environment Variables

Create/edit `.env` file:

```bash
# Server Configuration
HOST=127.0.0.1
PORT=8080

# Data Directory (container path)
DATA_DIR=/app/data

# Logging
RUST_LOG=info
ACTIX_ENV=production
```

### Production Configuration

For production servers, consider:

1. **Reverse Proxy** (nginx/traefik):
   ```nginx
   location / {
       proxy_pass http://localhost:10802;
       proxy_set_header Host $host;
       proxy_set_header X-Real-IP $remote_addr;
   }
   ```

2. **SSL/TLS Certificate**
3. **Firewall Configuration**
4. **Monitoring Setup** (Prometheus + Grafana)

---

## 🔒 Security Considerations

### SSH Security
- Use strong SSH keys (RSA 4096-bit or ED25519)
- Disable password authentication
- Use non-standard SSH ports if needed
- Restrict SSH access by IP when possible

### Container Security
- Containers run as non-root user
- Read-only data mounting in production
- Regular security updates

### Network Security
- Configure firewall rules
- Use reverse proxy for SSL termination
- Consider VPN for management access

---

## 📊 Deployment Monitoring

### Metrics Collection

The service exposes Prometheus metrics at `/metrics`:

```bash
# Check metrics
curl http://your-server:10802/metrics
```

### Log Monitoring

```bash
# Follow logs
./run.sh logs

# Check specific service
podman logs chans_trmnl_server

# Export logs
podman logs chans_trmnl_server > deployment.log
```

---

## 🔄 Rollback Procedures

### Automatic Backup

The deployment workflow automatically creates backups:
- Stored in: `{DEPLOY_DIRECTORY}_backup_YYYYMMDD_HHMMSS`
- Keeps last 3 backups

### Manual Rollback

```bash
# List available backups
ls -la /opt/chans_trmnl_server_backup_*

# Rollback to previous version
cd /opt
sudo mv chans_trmnl_server chans_trmnl_server_failed
sudo mv chans_trmnl_server_backup_20231201_143022 chans_trmnl_server
cd chans_trmnl_server
./run.sh prod
```

---

## 🚀 Scaling Considerations

### Horizontal Scaling

For high-traffic scenarios:

1. **Load Balancer**: Use nginx/HAProxy
2. **Multiple Instances**: Deploy on multiple servers
3. **Shared Data**: Use network storage for CSV data
4. **Database**: Consider migrating from CSV to database

### Vertical Scaling

```yaml
# In compose.yaml, add resource limits
services:
  actix-prod:
    # ... other config
    deploy:
      resources:
        limits:
          memory: 512M
          cpus: '0.5'
```

---

## 📞 Support

### Getting Help

1. **Check logs**: `./run.sh logs`
2. **Verify health**: `curl http://localhost:10802/health`
3. **Review this documentation**
4. **Check GitHub issues**

### Reporting Issues

When reporting deployment issues, include:
- Server OS and version
- Podman/Docker version
- Deployment logs
- Error messages
- Configuration files (without secrets)

---

## 📝 Example Deployment Commands

```bash
# Complete deployment workflow
./run.sh stop              # Stop existing containers
./run.sh clean             # Clean up old images  
./run.sh prod              # Deploy production
./run.sh logs --tail 20    # Check recent logs
curl http://localhost:10802/health  # Verify health
```

This deployment guide should cover all scenarios for getting Chan's Terminal Server running in production! 🎉