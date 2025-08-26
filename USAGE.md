# Klartext Development Environment Usage Guide

This guide covers detailed usage instructions for all components of the Klartext development environment.

## Table of Contents

1. [Initial Setup](#initial-setup)
2. [System Setup](#system-setup)
3. [Services Management](#services-management)
4. [Nginx Configuration](#nginx-configuration)
5. [Development Certificates](#development-certificates)
6. [Ollama Models](#ollama-models)
7. [Troubleshooting](#troubleshooting)

## Initial Setup

### Quick Start

```bash
# One-liner installation
curl -fsSL https://raw.githubusercontent.com/schnaq/homebrew-klartext/main/quick-install.sh | bash
```

### Manual Installation

```bash
# Add the tap
brew tap schnaq/klartext

# Install all components
brew install klartext-system-setup klartext-services klartext-nginx-config klartext-dev-certificates klartext-ollama-models
```

## System Setup

The `klartext-system-setup` formula installs essential development tools:

### What's Included
- Node.js (LTS version)
- PostgreSQL client tools
- Redis client tools
- Git configuration helpers
- Development environment variables

### Post-Installation

```bash
# Verify installation
node --version
psql --version
redis-cli --version

# Set up environment variables (if not automatically configured)
echo 'export KLARTEXT_ENV=development' >> ~/.zshrc
source ~/.zshrc
```

## Services Management

The `klartext-services` formula manages database and application services:

### Available Services
- PostgreSQL database server
- Redis cache server

### Service Commands

```bash
# Start all services
brew services start postgresql@14
brew services start redis

# Stop all services
brew services stop postgresql@14
brew services stop redis

# Restart services
brew services restart postgresql@14
brew services restart redis

# Check service status
brew services list | grep -E "(postgresql|redis)"
```

### Database Setup

```bash
# Create development database
createdb klartext_development

# Connect to database
psql klartext_development

# Run migrations (if applicable)
# This depends on your specific application setup
```

### Redis Configuration

```bash
# Connect to Redis
redis-cli

# Test Redis connection
redis-cli ping
# Should return: PONG
```

## Nginx Configuration

The `klartext-nginx-config` formula sets up reverse proxy for local development:

### Configuration Files

- Main config: `/usr/local/etc/nginx/nginx.conf`
- Site configs: `/usr/local/etc/nginx/sites-available/`
- Enabled sites: `/usr/local/etc/nginx/sites-enabled/`

### Managing Nginx

```bash
# Start Nginx
brew services start nginx

# Stop Nginx
brew services stop nginx

# Reload configuration
nginx -s reload

# Test configuration
nginx -t
```

### Development Domains

Default configured domains:
- `klartext.local` → `localhost:3000`
- `api.klartext.local` → `localhost:4000`
- `admin.klartext.local` → `localhost:5000`

### Adding Custom Domains

1. Create site configuration:
```bash
sudo nano /usr/local/etc/nginx/sites-available/myapp.local
```

2. Add configuration:
```nginx
server {
    listen 80;
    listen 443 ssl;
    server_name myapp.local;

    ssl_certificate /usr/local/etc/nginx/ssl/klartext.local.crt;
    ssl_certificate_key /usr/local/etc/nginx/ssl/klartext.local.key;

    location / {
        proxy_pass http://localhost:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

3. Enable the site:
```bash
sudo ln -s /usr/local/etc/nginx/sites-available/myapp.local /usr/local/etc/nginx/sites-enabled/
sudo nginx -s reload
```

4. Add to hosts file:
```bash
echo "127.0.0.1 myapp.local" | sudo tee -a /etc/hosts
```

## Development Certificates

The `klartext-dev-certificates` formula creates SSL certificates for local development:

### Certificate Locations

- CA Certificate: `/usr/local/etc/ssl/certs/klartext-ca.crt`
- Site Certificates: `/usr/local/etc/nginx/ssl/`

### Managing Certificates

```bash
# View certificate info
openssl x509 -in /usr/local/etc/nginx/ssl/klartext.local.crt -text -noout

# Verify certificate chain
openssl verify -CAfile /usr/local/etc/ssl/certs/klartext-ca.crt /usr/local/etc/nginx/ssl/klartext.local.crt
```

### Browser Trust Setup

The certificates are automatically trusted in the system keychain. If you encounter SSL warnings:

1. Open Keychain Access
2. Find "Klartext Development CA"
3. Double-click and set to "Always Trust"

### Creating Additional Certificates

```bash
# Generate new certificate for custom domain
sudo openssl req -new -keyout /usr/local/etc/nginx/ssl/custom.local.key \
    -out /usr/local/etc/nginx/ssl/custom.local.csr \
    -config /usr/local/etc/ssl/openssl.conf

sudo openssl ca -config /usr/local/etc/ssl/openssl.conf \
    -in /usr/local/etc/nginx/ssl/custom.local.csr \
    -out /usr/local/etc/nginx/ssl/custom.local.crt
```

## Ollama Models

The `klartext-ollama-models` formula installs AI models for local development:

### Available Models
- `llama2:7b` - General purpose language model
- `codellama:7b` - Code-specific language model
- `mistral:7b` - Fast, efficient language model

### Managing Models

```bash
# List installed models
ollama list

# Pull additional models
ollama pull llama2:13b

# Remove models
ollama rm llama2:7b

# Run a model
ollama run llama2:7b
```

### API Usage

```bash
# Start Ollama service
brew services start ollama

# Test API endpoint
curl http://localhost:11434/api/generate -d '{
  "model": "llama2:7b",
  "prompt": "Hello, how are you?",
  "stream": false
}'
```

### Integration Examples

#### JavaScript/Node.js
```javascript
const response = await fetch('http://localhost:11434/api/generate', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({
    model: 'llama2:7b',
    prompt: 'Your prompt here',
    stream: false
  })
});
const data = await response.json();
console.log(data.response);
```

#### Python
```python
import requests

response = requests.post('http://localhost:11434/api/generate', 
  json={
    'model': 'llama2:7b',
    'prompt': 'Your prompt here',
    'stream': False
  })
print(response.json()['response'])
```

## Troubleshooting

### Common Issues

#### Nginx Won't Start
```bash
# Check if port 80/443 is in use
sudo lsof -i :80
sudo lsof -i :443

# Check nginx configuration
nginx -t

# View nginx logs
tail -f /usr/local/var/log/nginx/error.log
```

#### Database Connection Issues
```bash
# Check if PostgreSQL is running
brew services list | grep postgresql

# Check database exists
psql -l

# Reset PostgreSQL data (destructive!)
rm -rf /usr/local/var/postgres
initdb /usr/local/var/postgres
```

#### SSL Certificate Issues
```bash
# Regenerate certificates
brew reinstall klartext-dev-certificates

# Clear browser SSL cache
# Chrome: Settings → Privacy → Clear browsing data → Cached images and files
# Safari: Develop → Empty Caches
```

#### Ollama Model Issues
```bash
# Check Ollama service status
brew services list | grep ollama

# Restart Ollama service
brew services restart ollama

# Check available disk space (models are large)
df -h
```

### Performance Optimization

#### Database Performance
```sql
-- PostgreSQL: Check slow queries
SELECT query, mean_time, calls 
FROM pg_stat_statements 
ORDER BY mean_time DESC 
LIMIT 10;
```

#### Nginx Performance
```nginx
# Add to nginx.conf for better performance
worker_processes auto;
worker_connections 1024;

gzip on;
gzip_types text/plain text/css application/json application/javascript text/xml application/xml;
```

#### System Resources
```bash
# Monitor system resources
top -o cpu
iostat 1
vm_stat 1

# Check disk usage
du -sh /usr/local/var/postgres
du -sh ~/.ollama
```

### Getting Help

1. Check service logs:
   - Nginx: `/usr/local/var/log/nginx/`
   - PostgreSQL: `/usr/local/var/log/postgres.log`
   - Redis: `/usr/local/var/log/redis.log`

2. Verify configurations:
   ```bash
   brew doctor
   nginx -t
   psql -c "SELECT version();"
   redis-cli ping
   ollama list
   ```

3. Reset environment:
   ```bash
   # Stop all services
   brew services stop --all
   
   # Reinstall components
   brew reinstall klartext-system-setup
   brew reinstall klartext-services
   # ... etc
   ```

For additional help, please file an issue in the GitHub repository.