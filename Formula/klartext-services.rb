class KlartextServices < Formula
  desc "Database and application services for Klartext development environment"
  homepage "https://github.com/schnaq/homebrew-klartext"
  version "1.0.0"
  license "MIT"

  # This formula doesn't have a source tarball, it manages services
  url "https://github.com/schnaq/homebrew-klartext/archive/refs/tags/v#{version}.tar.gz", using: :nounzip
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  depends_on "postgresql@14"
  depends_on "redis"

  def install
    # Create a marker file to indicate this formula is installed
    (prefix/"installed").write("klartext-services")

    # Create service management scripts
    service_manager = <<~EOS
      #!/bin/bash
      set -e

      POSTGRES_SERVICE="postgresql@14"
      REDIS_SERVICE="redis"

      # Colors for output
      RED='\\033[0;31m'
      GREEN='\\033[0;32m'
      YELLOW='\\033[1;33m'
      BLUE='\\033[0;34m'
      NC='\\033[0m' # No Color

      print_status() {
          echo -e "${BLUE}[SERVICES]${NC} $1"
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

      # Function to check service status
      check_service() {
          local service=$1
          if brew services list | grep -q "$service.*started"; then
              echo "running"
          else
              echo "stopped"
          fi
      }

      # Function to start services
      start_services() {
          print_status "Starting Klartext services..."
          
          # Start PostgreSQL
          local pg_status=$(check_service "$POSTGRES_SERVICE")
          if [ "$pg_status" = "running" ]; then
              print_success "PostgreSQL is already running"
          else
              print_status "Starting PostgreSQL..."
              if brew services start "$POSTGRES_SERVICE"; then
                  print_success "PostgreSQL started"
              else
                  print_error "Failed to start PostgreSQL"
              fi
          fi
          
          # Start Redis
          local redis_status=$(check_service "$REDIS_SERVICE")
          if [ "$redis_status" = "running" ]; then
              print_success "Redis is already running"
          else
              print_status "Starting Redis..."
              if brew services start "$REDIS_SERVICE"; then
                  print_success "Redis started"
              else
                  print_error "Failed to start Redis"
              fi
          fi
      }

      # Function to stop services
      stop_services() {
          print_status "Stopping Klartext services..."
          
          brew services stop "$POSTGRES_SERVICE" || print_warning "Failed to stop PostgreSQL"
          brew services stop "$REDIS_SERVICE" || print_warning "Failed to stop Redis"
          
          print_success "Services stopped"
      }

      # Function to restart services
      restart_services() {
          print_status "Restarting Klartext services..."
          stop_services
          sleep 2
          start_services
      }

      # Function to show service status
      show_status() {
          print_status "Klartext service status:"
          echo
          
          local pg_status=$(check_service "$POSTGRES_SERVICE")
          local redis_status=$(check_service "$REDIS_SERVICE")
          
          echo "PostgreSQL: $pg_status"
          echo "Redis: $redis_status"
          echo
          
          if [ "$pg_status" = "running" ]; then
              echo "PostgreSQL connection info:"
              echo "  Host: localhost"
              echo "  Port: 5432"
              echo "  User: $(whoami)"
              echo
          fi
          
          if [ "$redis_status" = "running" ]; then
              echo "Redis connection info:"
              echo "  Host: localhost"
              echo "  Port: 6379"
              echo
          fi
      }

      # Function to create development database
      setup_database() {
          print_status "Setting up development database..."
          
          local pg_status=$(check_service "$POSTGRES_SERVICE")
          if [ "$pg_status" != "running" ]; then
              print_error "PostgreSQL is not running. Please start services first."
              exit 1
          fi
          
          local db_name="klartext_development"
          
          if psql -lqt | cut -d \\| -f 1 | grep -qw "$db_name"; then
              print_success "Database '$db_name' already exists"
          else
              print_status "Creating database '$db_name'..."
              if createdb "$db_name"; then
                  print_success "Database '$db_name' created"
              else
                  print_error "Failed to create database '$db_name'"
                  exit 1
              fi
          fi
          
          print_status "Database setup complete!"
          echo "Connect with: psql $db_name"
      }

      # Function to test connections
      test_connections() {
          print_status "Testing service connections..."
          
          # Test PostgreSQL
          if psql -c "SELECT version();" >/dev/null 2>&1; then
              print_success "PostgreSQL connection: OK"
          else
              print_error "PostgreSQL connection: FAILED"
          fi
          
          # Test Redis
          if redis-cli ping >/dev/null 2>&1; then
              print_success "Redis connection: OK"
          else
              print_error "Redis connection: FAILED"
          fi
      }

      # Main command dispatcher
      case "$1" in
          start)
              start_services
              ;;
          stop)
              stop_services
              ;;
          restart)
              restart_services
              ;;
          status)
              show_status
              ;;
          setup-db)
              setup_database
              ;;
          test)
              test_connections
              ;;
          *)
              echo "Usage: klartext-services {start|stop|restart|status|setup-db|test}"
              echo
              echo "Commands:"
              echo "  start     Start PostgreSQL and Redis services"
              echo "  stop      Stop PostgreSQL and Redis services"
              echo "  restart   Restart PostgreSQL and Redis services"
              echo "  status    Show service status and connection info"
              echo "  setup-db  Create development database"
              echo "  test      Test service connections"
              exit 1
              ;;
      esac
    EOS

    (bin/"klartext-services").write(service_manager)
    chmod 0755, bin/"klartext-services"

    # Create PostgreSQL configuration
    pg_config = <<~EOS
      # Klartext PostgreSQL Configuration
      # Custom configuration for development

      # Connection Settings
      listen_addresses = 'localhost'
      port = 5432
      max_connections = 100

      # Memory Settings (adjusted for development)
      shared_buffers = 128MB
      effective_cache_size = 256MB

      # Logging
      logging_collector = on
      log_directory = 'log'
      log_filename = 'postgresql-%Y-%m-%d_%H%M%S.log'
      log_statement = 'all'
      log_min_duration_statement = 1000

      # Development optimizations
      fsync = off
      synchronous_commit = off
      full_page_writes = off
      checkpoint_segments = 32
      checkpoint_completion_target = 0.9
      wal_buffers = 16MB

      # Query tuning
      random_page_cost = 1.1
      effective_io_concurrency = 200
    EOS

    (etc/"klartext").mkpath
    (etc/"klartext/postgresql.conf").write(pg_config)

    # Create Redis configuration
    redis_config = <<~EOS
      # Klartext Redis Configuration
      # Custom configuration for development

      # Network
      bind 127.0.0.1
      port 6379

      # General
      daemonize no
      save 900 1
      save 300 10
      save 60 10000

      # Memory
      maxmemory 256mb
      maxmemory-policy allkeys-lru

      # Logging
      loglevel notice
      logfile ""

      # Development settings
      stop-writes-on-bgsave-error no
    EOS

    (etc/"klartext/redis.conf").write(redis_config)
  end

  def post_install
    puts "Klartext services installed!"
    puts ""
    puts "Available commands:"
    puts "  klartext-services start     - Start all services"
    puts "  klartext-services stop      - Stop all services"
    puts "  klartext-services status    - Check service status"
    puts "  klartext-services setup-db  - Create development database"
    puts "  klartext-services test      - Test connections"
    puts ""
    puts "To start services now, run:"
    puts "  klartext-services start"
  end

  def caveats
    <<~EOS
      Klartext services are ready!

      Services included:
        • PostgreSQL #{Formula["postgresql@14"].version} (localhost:5432)
        • Redis #{Formula["redis"].version} (localhost:6379)

      Management commands:
        klartext-services start      Start all services
        klartext-services stop       Stop all services  
        klartext-services restart    Restart all services
        klartext-services status     Show service status
        klartext-services setup-db   Create development database
        klartext-services test       Test connections

      Configuration files:
        PostgreSQL: #{etc}/klartext/postgresql.conf
        Redis: #{etc}/klartext/redis.conf

      To start services automatically at login:
        brew services start postgresql@14
        brew services start redis

      Create your development database:
        klartext-services setup-db

      Test connections:
        klartext-services test
    EOS
  end

  test do
    # Test that our service manager script exists and is executable
    assert_predicate bin/"klartext-services", :exist?
    assert_predicate bin/"klartext-services", :executable?

    # Test that configuration files were created
    assert_predicate etc/"klartext/postgresql.conf", :exist?
    assert_predicate etc/"klartext/redis.conf", :exist?

    # Test that marker file exists
    assert_predicate prefix/"installed", :exist?
    assert_equal "klartext-services", File.read(prefix/"installed").strip
  end
end