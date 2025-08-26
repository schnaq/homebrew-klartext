class KlartextOllamaModels < Formula
  desc "Ollama AI models platform for Klartext development environment"
  homepage "https://github.com/schnaq/homebrew-klartext"
  version "1.0.0"
  license "MIT"

  # This formula doesn't have a source tarball, it manages Ollama models
  url "https://github.com/schnaq/homebrew-klartext/archive/refs/tags/v#{version}.tar.gz", using: :nounzip
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  depends_on "ollama"

  def install
    # Create a marker file to indicate this formula is installed
    (prefix/"installed").write("klartext-ollama-models")

    # Create Ollama management script
    ollama_manager = <<~EOS
      #!/bin/bash
      set -e

      # Default models to install
      DEFAULT_MODELS=(
          "llama2:7b"
          "codellama:7b"
          "mistral:7b"
      )

      # Colors for output
      RED='\\033[0;31m'
      GREEN='\\033[0;32m'
      YELLOW='\\033[1;33m'
      BLUE='\\033[0;34m'
      NC='\\033[0m' # No Color

      print_status() {
          echo -e "${BLUE}[OLLAMA]${NC} $1"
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

      # Function to check if Ollama is running
      check_ollama_service() {
          if pgrep -f "ollama serve" >/dev/null 2>&1; then
              return 0
          else
              return 1
          fi
      }

      # Function to start Ollama service
      start_ollama() {
          print_status "Checking Ollama service..."
          
          if check_ollama_service; then
              print_success "Ollama is already running"
              return 0
          fi

          print_status "Starting Ollama service..."
          
          # Try to start via brew services first
          if brew services list | grep -q ollama; then
              brew services start ollama
              sleep 5
              
              if check_ollama_service; then
                  print_success "Ollama service started"
                  return 0
              fi
          fi

          # Fallback: start manually in background
          print_status "Starting Ollama manually..."
          ollama serve >/dev/null 2>&1 &
          sleep 5

          if check_ollama_service; then
              print_success "Ollama service started manually"
              return 0
          else
              print_error "Failed to start Ollama service"
              return 1
          fi
      }

      # Function to wait for Ollama API
      wait_for_api() {
          local max_attempts=30
          local attempt=1

          print_status "Waiting for Ollama API to be ready..."

          while [ $attempt -le $max_attempts ]; do
              if curl -s "http://localhost:11434/api/tags" >/dev/null 2>&1; then
                  print_success "Ollama API is ready"
                  return 0
              fi

              echo -n "."
              sleep 2
              ((attempt++))
          done

          echo
          print_error "Ollama API failed to start within 60 seconds"
          return 1
      }

      # Function to check if model exists
      model_exists() {
          local model=$1
          ollama list | grep -q "^$model"
      }

      # Function to install a model
      install_model() {
          local model=$1
          
          if [ -z "$model" ]; then
              print_error "Model name required"
              return 1
          fi

          if model_exists "$model"; then
              print_success "Model '$model' already installed"
              return 0
          fi

          print_status "Installing model '$model'..."
          print_warning "This may take several minutes depending on model size..."

          if ollama pull "$model"; then
              print_success "Model '$model' installed successfully"
          else
              print_error "Failed to install model '$model'"
              return 1
          fi
      }

      # Function to install default models
      install_default_models() {
          print_status "Installing default Klartext models..."
          local failed_models=()

          for model in "${DEFAULT_MODELS[@]}"; do
              if ! install_model "$model"; then
                  failed_models+=("$model")
              fi
          done

          if [ ${#failed_models[@]} -eq 0 ]; then
              print_success "All default models installed successfully"
          else
              print_warning "Some models failed to install:"
              for model in "${failed_models[@]}"; do
                  print_warning "  • $model"
              done
          fi
      }

      # Function to remove a model
      remove_model() {
          local model=$1
          
          if [ -z "$model" ]; then
              print_error "Model name required"
              return 1
          fi

          if ! model_exists "$model"; then
              print_warning "Model '$model' is not installed"
              return 0
          fi

          print_status "Removing model '$model'..."
          if ollama rm "$model"; then
              print_success "Model '$model' removed"
          else
              print_error "Failed to remove model '$model'"
              return 1
          fi
      }

      # Function to list models
      list_models() {
          print_status "Installed models:"
          echo
          
          if ollama list >/dev/null 2>&1; then
              ollama list
          else
              print_error "Cannot connect to Ollama. Is the service running?"
              return 1
          fi
      }

      # Function to test model
      test_model() {
          local model=${1:-"llama2:7b"}
          local prompt=${2:-"Hello, how are you?"}
          
          print_status "Testing model '$model' with prompt: '$prompt'"
          
          if ! model_exists "$model"; then
              print_error "Model '$model' is not installed"
              return 1
          fi

          print_status "Generating response (this may take a moment)..."
          
          local response
          response=$(ollama run "$model" "$prompt" 2>/dev/null | head -5)
          
          if [ -n "$response" ]; then
              print_success "Model test successful"
              echo
              echo "Response:"
              echo "$response"
          else
              print_error "Model test failed"
              return 1
          fi
      }

      # Function to show model info
      show_model_info() {
          local model=$1
          
          if [ -z "$model" ]; then
              print_error "Model name required"
              return 1
          fi

          if ! model_exists "$model"; then
              print_error "Model '$model' is not installed"
              return 1
          fi

          print_status "Information for model '$model':"
          echo
          
          # Show model details from ollama show if available
          if ollama show "$model" >/dev/null 2>&1; then
              ollama show "$model"
          else
              print_warning "Detailed information not available for '$model'"
          fi
      }

      # Function to check API status
      check_api() {
          print_status "Checking Ollama API status..."
          
          if curl -s "http://localhost:11434/api/tags" >/dev/null 2>&1; then
              print_success "API is responding at http://localhost:11434"
              
              print_status "API endpoints available:"
              echo "  • POST /api/generate - Generate text"
              echo "  • POST /api/chat - Chat completion"
              echo "  • GET /api/tags - List models"
              echo "  • POST /api/pull - Pull models"
              echo "  • DELETE /api/delete - Delete models"
          else
              print_error "API is not responding"
              print_status "Try starting the service: klartext-ollama start"
              return 1
          fi
      }

      # Function to show usage examples
      show_examples() {
          cat << 'EOF'
      Ollama API Usage Examples:

      1. Generate text (curl):
         curl http://localhost:11434/api/generate -d '{
           "model": "llama2:7b",
           "prompt": "Why is the sky blue?",
           "stream": false
         }'

      2. Chat completion (curl):
         curl http://localhost:11434/api/chat -d '{
           "model": "llama2:7b",
           "messages": [
             {"role": "user", "content": "Hello!"}
           ],
           "stream": false
         }'

      3. JavaScript example:
         const response = await fetch('http://localhost:11434/api/generate', {
           method: 'POST',
           headers: { 'Content-Type': 'application/json' },
           body: JSON.stringify({
             model: 'llama2:7b',
             prompt: 'Your question here',
             stream: false
           })
         });
         const data = await response.json();
         console.log(data.response);

      4. Python example:
         import requests
         
         response = requests.post('http://localhost:11434/api/generate', 
           json={
             'model': 'llama2:7b',
             'prompt': 'Your question here',
             'stream': False
           })
         print(response.json()['response'])

      Available models:
        • llama2:7b - General purpose, good balance of speed/quality
        • codellama:7b - Optimized for code generation and understanding
        • mistral:7b - Fast and efficient, good for quick responses

      For more information: https://github.com/jmorganca/ollama/blob/main/docs/api.md
      EOF
      }

      # Main command dispatcher
      case "$1" in
          install)
              start_ollama
              wait_for_api
              if [ -n "$2" ]; then
                  install_model "$2"
              else
                  install_default_models
              fi
              ;;
          remove)
              remove_model "$2"
              ;;
          list)
              list_models
              ;;
          test)
              test_model "$2" "$3"
              ;;
          info)
              show_model_info "$2"
              ;;
          start)
              start_ollama
              wait_for_api
              ;;
          status)
              check_api
              ;;
          examples)
              show_examples
              ;;
          *)
              echo "Usage: klartext-ollama {install|remove|list|test|info|start|status|examples}"
              echo
              echo "Commands:"
              echo "  install [model]     Install model (default: all default models)"
              echo "  remove <model>      Remove a model"
              echo "  list               List installed models"
              echo "  test [model] [text] Test a model (default: llama2:7b)"
              echo "  info <model>       Show model information"
              echo "  start              Start Ollama service"
              echo "  status             Check API status"
              echo "  examples           Show usage examples"
              echo
              echo "Default models:"
              for model in "${DEFAULT_MODELS[@]}"; do
                  echo "  • $model"
              done
              exit 1
              ;;
      esac
    EOS

    (bin/"klartext-ollama").write(ollama_manager)
    chmod 0755, bin/"klartext-ollama"

    # Create Ollama configuration
    ollama_config = <<~EOS
      # Klartext Ollama Configuration
      
      # Default models for development
      KLARTEXT_OLLAMA_MODELS="llama2:7b codellama:7b mistral:7b"
      
      # API settings
      OLLAMA_HOST="localhost:11434"
      OLLAMA_MODELS_PATH="$HOME/.ollama/models"
      
      # Performance settings
      OLLAMA_NUM_PARALLEL=2
      OLLAMA_MAX_LOADED_MODELS=3
      OLLAMA_MAX_QUEUE=512
      
      # Development optimizations
      OLLAMA_DEBUG=false
      OLLAMA_FLASH_ATTENTION=true
    EOS

    (etc/"klartext").mkpath
    (etc/"klartext/ollama.conf").write(ollama_config)
  end

  def post_install
    puts ""
    puts "Ollama is installed and ready!"
    puts ""
    puts "To start Ollama and install default models:"
    puts "  klartext-ollama install"
    puts ""
    puts "This will install:"
    puts "  • llama2:7b (general purpose)"
    puts "  • codellama:7b (code generation)"  
    puts "  • mistral:7b (fast responses)"
    puts ""
    puts "Note: Model installation requires internet connection"
    puts "      and may take several minutes per model."
  end

  def caveats
    <<~EOS
      Ollama AI models platform is ready!

      Management commands:
        klartext-ollama install        Install default models
        klartext-ollama install <model> Install specific model
        klartext-ollama remove <model>  Remove a model
        klartext-ollama list           List installed models
        klartext-ollama test [model]   Test a model
        klartext-ollama info <model>   Show model information
        klartext-ollama start          Start Ollama service
        klartext-ollama status         Check API status
        klartext-ollama examples       Show usage examples

      Default models:
        • llama2:7b - General purpose language model (~3.8GB)
        • codellama:7b - Code-focused language model (~3.8GB)
        • mistral:7b - Fast and efficient model (~4.1GB)

      API endpoint: http://localhost:11434

      To get started:
        1. Install models: klartext-ollama install
        2. Test API: klartext-ollama status
        3. Try a model: klartext-ollama test llama2:7b "Hello!"

      Note: Models are large files (3-4GB each) and require:
        • Internet connection for download
        • Sufficient disk space (~12GB for all default models)
        • Time for download (varies by connection speed)

      Configuration: #{etc}/klartext/ollama.conf

      For usage examples and API documentation:
        klartext-ollama examples
    EOS
  end

  test do
    # Test that our Ollama manager script exists and is executable
    assert_predicate bin/"klartext-ollama", :exist?
    assert_predicate bin/"klartext-ollama", :executable?

    # Test that configuration file was created
    assert_predicate etc/"klartext/ollama.conf", :exist?

    # Test that marker file exists
    assert_predicate prefix/"installed", :exist?
    assert_equal "klartext-ollama-models", File.read(prefix/"installed").strip
  end
end