class KlartextNginxConfig < Formula
  desc "Nginx reverse proxy configuration for Klartext development environment"
  homepage "https://github.com/schnaq/homebrew-klartext"
  version "1.0.0"
  license "MIT"

  # This formula doesn't have a source tarball, it configures nginx
  url "https://github.com/schnaq/homebrew-klartext/archive/refs/tags/v#{version}.tar.gz", using: :nounzip
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  depends_on "nginx"

  def install
    # Create a marker file to indicate this formula is installed
    (prefix/"installed").write("klartext-nginx-config")

    # Main nginx configuration
    nginx_conf = <<~EOS
      user #{ENV["USER"]} staff;
      worker_processes auto;
      pid /usr/local/var/run/nginx.pid;

      events {
          worker_connections 1024;
          use kqueue;
          multi_accept on;
      }

      http {
          # Basic Settings
          sendfile on;
          tcp_nopush on;
          tcp_nodelay on;
          keepalive_timeout 65;
          types_hash_max_size 2048;

          include /usr/local/etc/nginx/mime.types;
          default_type application/octet-stream;

          # Logging Settings
          log_format main '$remote_addr - $remote_user [$time_local] "$request" '
                          '$status $body_bytes_sent "$http_referer" '
                          '"$http_user_agent" "$http_x_forwarded_for"';

          access_log /usr/local/var/log/nginx/access.log main;
          error_log /usr/local/var/log/nginx/error.log;

          # Gzip Settings
          gzip on;
          gzip_vary on;
          gzip_proxied any;
          gzip_comp_level 6;
          gzip_types
              text/plain
              text/css
              text/xml
              text/javascript
              application/json
              application/javascript
              application/xml
              application/rss+xml
              application/atom+xml;

          # SSL Settings
          ssl_protocols TLSv1.2 TLSv1.3;
          ssl_prefer_server_ciphers on;
          ssl_ciphers ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384;

          # Include site configurations
          include /usr/local/etc/nginx/sites-enabled/*;

          # Default server (fallback)
          server {
              listen 80 default_server;
              listen 443 ssl default_server;
              server_name _;

              ssl_certificate /usr/local/etc/nginx/ssl/default.crt;
              ssl_certificate_key /usr/local/etc/nginx/ssl/default.key;

              location / {
                  return 444;
              }
          }
      }
    EOS

    (etc/"nginx").mkpath
    (etc/"nginx/nginx.conf").write(nginx_conf)

    # Create sites-available and sites-enabled directories
    (etc/"nginx/sites-available").mkpath
    (etc/"nginx/sites-enabled").mkpath
    (etc/"nginx/ssl").mkpath

    # Klartext main site configuration
    klartext_site = <<~EOS
      server {
          listen 80;
          listen 443 ssl http2;
          server_name klartext.local;

          ssl_certificate /usr/local/etc/nginx/ssl/klartext.local.crt;
          ssl_certificate_key /usr/local/etc/nginx/ssl/klartext.local.key;

          # Security headers
          add_header X-Frame-Options "SAMEORIGIN" always;
          add_header X-XSS-Protection "1; mode=block" always;
          add_header X-Content-Type-Options "nosniff" always;
          add_header Referrer-Policy "strict-origin-when-cross-origin" always;

          # Proxy settings
          proxy_http_version 1.1;
          proxy_set_header Upgrade $http_upgrade;
          proxy_set_header Connection 'upgrade';
          proxy_set_header Host $host;
          proxy_set_header X-Real-IP $remote_addr;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header X-Forwarded-Proto $scheme;
          proxy_cache_bypass $http_upgrade;

          # Main application
          location / {
              proxy_pass http://localhost:3000;
          }

          # WebSocket support
          location /ws {
              proxy_pass http://localhost:3000;
              proxy_http_version 1.1;
              proxy_set_header Upgrade $http_upgrade;
              proxy_set_header Connection "upgrade";
          }

          # Static assets with caching
          location ~* \\.(js|css|png|jpg|jpeg|gif|ico|svg|woff|woff2|ttf|eot)$ {
              proxy_pass http://localhost:3000;
              expires 1y;
              add_header Cache-Control "public, immutable";
          }
      }
    EOS

    (etc/"nginx/sites-available/klartext.local").write(klartext_site)

    # API site configuration
    api_site = <<~EOS
      server {
          listen 80;
          listen 443 ssl http2;
          server_name api.klartext.local;

          ssl_certificate /usr/local/etc/nginx/ssl/klartext.local.crt;
          ssl_certificate_key /usr/local/etc/nginx/ssl/klartext.local.key;

          # Security headers
          add_header X-Frame-Options "DENY" always;
          add_header X-Content-Type-Options "nosniff" always;
          add_header X-XSS-Protection "1; mode=block" always;

          # CORS headers for development
          add_header Access-Control-Allow-Origin "https://klartext.local" always;
          add_header Access-Control-Allow-Methods "GET, POST, PUT, DELETE, OPTIONS" always;
          add_header Access-Control-Allow-Headers "DNT,User-Agent,X-Requested-With,If-Modified-Since,Cache-Control,Content-Type,Range,Authorization" always;
          add_header Access-Control-Allow-Credentials "true" always;

          # Handle preflight requests
          if ($request_method = 'OPTIONS') {
              return 204;
          }

          # Proxy settings
          proxy_http_version 1.1;
          proxy_set_header Host $host;
          proxy_set_header X-Real-IP $remote_addr;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header X-Forwarded-Proto $scheme;

          # API endpoints
          location / {
              proxy_pass http://localhost:4000;
          }

          # Health check endpoint
          location /health {
              proxy_pass http://localhost:4000/health;
              access_log off;
          }
      }
    EOS

    (etc/"nginx/sites-available/api.klartext.local").write(api_site)

    # Admin site configuration
    admin_site = <<~EOS
      server {
          listen 80;
          listen 443 ssl http2;
          server_name admin.klartext.local;

          ssl_certificate /usr/local/etc/nginx/ssl/klartext.local.crt;
          ssl_certificate_key /usr/local/etc/nginx/ssl/klartext.local.key;

          # Security headers
          add_header X-Frame-Options "SAMEORIGIN" always;
          add_header X-XSS-Protection "1; mode=block" always;
          add_header X-Content-Type-Options "nosniff" always;
          add_header Referrer-Policy "strict-origin-when-cross-origin" always;

          # Admin interface authentication (basic for development)
          # auth_basic "Klartext Admin";
          # auth_basic_user_file /usr/local/etc/nginx/.htpasswd;

          # Proxy settings
          proxy_http_version 1.1;
          proxy_set_header Host $host;
          proxy_set_header X-Real-IP $remote_addr;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header X-Forwarded-Proto $scheme;

          # Admin application
          location / {
              proxy_pass http://localhost:5000;
          }
      }
    EOS

    (etc/"nginx/sites-available/admin.klartext.local").write(admin_site)

    # Create nginx management script
    nginx_manager = <<~EOS
      #!/bin/bash
      set -e

      NGINX_CONFIG="/usr/local/etc/nginx/nginx.conf"
      SITES_AVAILABLE="/usr/local/etc/nginx/sites-available"
      SITES_ENABLED="/usr/local/etc/nginx/sites-enabled"

      # Colors for output
      RED='\\033[0;31m'
      GREEN='\\033[0;32m'
      YELLOW='\\033[1;33m'
      BLUE='\\033[0;34m'
      NC='\\033[0m' # No Color

      print_status() {
          echo -e "${BLUE}[NGINX]${NC} $1"
      }

      print_success() {
          echo -e "${GREEN}[SUCCESS]${NC} $1"
      }

      print_error() {
          echo -e "${RED}[ERROR]${NC} $1"
      }

      print_warning() {
          echo -e "${YELLOW}[WARNING]${NC} $1"
      }

      # Function to test nginx configuration
      test_config() {
          print_status "Testing nginx configuration..."
          if nginx -t; then
              print_success "Configuration is valid"
              return 0
          else
              print_error "Configuration has errors"
              return 1
          fi
      }

      # Function to reload nginx
      reload_nginx() {
          print_status "Reloading nginx..."
          if test_config; then
              nginx -s reload
              print_success "Nginx reloaded"
          else
              print_error "Cannot reload - configuration errors"
              return 1
          fi
      }

      # Function to enable a site
      enable_site() {
          local site=$1
          if [ -z "$site" ]; then
              print_error "Site name required"
              return 1
          fi

          if [ ! -f "$SITES_AVAILABLE/$site" ]; then
              print_error "Site '$site' not found in sites-available"
              return 1
          fi

          if [ -L "$SITES_ENABLED/$site" ]; then
              print_warning "Site '$site' is already enabled"
              return 0
          fi

          ln -s "$SITES_AVAILABLE/$site" "$SITES_ENABLED/$site"
          print_success "Site '$site' enabled"
          reload_nginx
      }

      # Function to disable a site
      disable_site() {
          local site=$1
          if [ -z "$site" ]; then
              print_error "Site name required"
              return 1
          fi

          if [ ! -L "$SITES_ENABLED/$site" ]; then
              print_warning "Site '$site' is not enabled"
              return 0
          fi

          rm "$SITES_ENABLED/$site"
          print_success "Site '$site' disabled"
          reload_nginx
      }

      # Function to list available sites
      list_sites() {
          print_status "Available sites:"
          if [ -d "$SITES_AVAILABLE" ]; then
              ls -1 "$SITES_AVAILABLE"
          fi

          echo
          print_status "Enabled sites:"
          if [ -d "$SITES_ENABLED" ]; then
              ls -1 "$SITES_ENABLED" 2>/dev/null || echo "None"
          fi
      }

      # Function to show nginx status
      show_status() {
          if brew services list | grep -q "nginx.*started"; then
              print_success "Nginx is running"
              
              print_status "Listening on:"
              netstat -an | grep LISTEN | grep -E "\\.(80|443)\\s"
              
              echo
              print_status "Recent access log entries:"
              tail -5 /usr/local/var/log/nginx/access.log 2>/dev/null || echo "No log entries"
          else
              print_warning "Nginx is not running"
          fi
      }

      # Function to update hosts file
      update_hosts() {
          print_status "Updating /etc/hosts for development domains..."
          
          local hosts_entries=(
              "127.0.0.1 klartext.local"
              "127.0.0.1 api.klartext.local"  
              "127.0.0.1 admin.klartext.local"
          )

          for entry in "${hosts_entries[@]}"; do
              if ! grep -q "$entry" /etc/hosts; then
                  echo "$entry" | sudo tee -a /etc/hosts >/dev/null
                  print_success "Added: $entry"
              else
                  print_success "Already exists: $entry"
              fi
          done
      }

      # Main command dispatcher
      case "$1" in
          enable)
              enable_site "$2"
              ;;
          disable)
              disable_site "$2"
              ;;
          list)
              list_sites
              ;;
          test)
              test_config
              ;;
          reload)
              reload_nginx
              ;;
          status)
              show_status
              ;;
          setup-hosts)
              update_hosts
              ;;
          *)
              echo "Usage: klartext-nginx {enable|disable|list|test|reload|status|setup-hosts}"
              echo
              echo "Commands:"
              echo "  enable <site>   Enable a site configuration"
              echo "  disable <site>  Disable a site configuration" 
              echo "  list           List available and enabled sites"
              echo "  test           Test nginx configuration"
              echo "  reload         Reload nginx configuration"
              echo "  status         Show nginx status"
              echo "  setup-hosts    Add development domains to /etc/hosts"
              exit 1
              ;;
      esac
    EOS

    (bin/"klartext-nginx").write(nginx_manager)
    chmod 0755, bin/"klartext-nginx"
  end

  def post_install
    # Create default SSL certificate (self-signed)
    ssl_dir = "#{etc}/nginx/ssl"
    system "mkdir", "-p", ssl_dir

    unless File.exist?("#{ssl_dir}/default.key")
      system "openssl", "req", "-x509", "-nodes", "-days", "365",
             "-newkey", "rsa:2048",
             "-keyout", "#{ssl_dir}/default.key",
             "-out", "#{ssl_dir}/default.crt",
             "-subj", "/C=US/ST=Development/L=Local/O=Klartext/CN=localhost"
    end

    # Enable default sites
    system bin/"klartext-nginx", "enable", "klartext.local"
    system bin/"klartext-nginx", "enable", "api.klartext.local" 
    system bin/"klartext-nginx", "enable", "admin.klartext.local"

    # Update hosts file
    system bin/"klartext-nginx", "setup-hosts"

    puts ""
    puts "Nginx configuration complete!"
    puts ""
    puts "To start nginx:"
    puts "  brew services start nginx"
    puts ""
    puts "Development domains configured:"
    puts "  https://klartext.local (→ localhost:3000)"
    puts "  https://api.klartext.local (→ localhost:4000)"
    puts "  https://admin.klartext.local (→ localhost:5000)"
  end

  def caveats
    <<~EOS
      Nginx is configured for Klartext development!

      Configuration files:
        Main config: #{etc}/nginx/nginx.conf
        Sites: #{etc}/nginx/sites-available/
        SSL certificates: #{etc}/nginx/ssl/

      Development domains:
        https://klartext.local → localhost:3000
        https://api.klartext.local → localhost:4000
        https://admin.klartext.local → localhost:5000

      Management commands:
        klartext-nginx enable <site>    Enable a site
        klartext-nginx disable <site>   Disable a site
        klartext-nginx list             List sites
        klartext-nginx test             Test configuration
        klartext-nginx reload           Reload configuration
        klartext-nginx status           Show status
        klartext-nginx setup-hosts      Update /etc/hosts

      To start nginx:
        brew services start nginx

      Note: You'll need SSL certificates for HTTPS. Install them with:
        brew install klartext-dev-certificates
    EOS
  end

  test do
    # Test that our nginx manager script exists and is executable
    assert_predicate bin/"klartext-nginx", :exist?
    assert_predicate bin/"klartext-nginx", :executable?

    # Test that configuration files were created
    assert_predicate etc/"nginx/nginx.conf", :exist?
    assert_predicate etc/"nginx/sites-available/klartext.local", :exist?
    assert_predicate etc/"nginx/sites-available/api.klartext.local", :exist?
    assert_predicate etc/"nginx/sites-available/admin.klartext.local", :exist?

    # Test that marker file exists
    assert_predicate prefix/"installed", :exist?
    assert_equal "klartext-nginx-config", File.read(prefix/"installed").strip
  end
end