class KlartextSystemSetup < Formula
  desc "Essential development tools and dependencies for Klartext development environment"
  homepage "https://github.com/schnaq/homebrew-klartext"
  version "1.0.0"
  license "MIT"

  # This formula doesn't have a source tarball, it manages dependencies
  url "https://github.com/schnaq/homebrew-klartext/archive/refs/tags/v#{version}.tar.gz", using: :nounzip
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  depends_on "node@18"
  depends_on "git"
  depends_on "curl"
  depends_on "wget"
  depends_on "jq"
  depends_on "postgresql@14" => :build

  def install
    # Create a marker file to indicate this formula is installed
    (prefix/"installed").write("klartext-system-setup")
    
    # Create environment configuration
    env_config = <<~EOS
      # Klartext Development Environment Configuration
      export KLARTEXT_ENV=development
      export NODE_ENV=development
      export POSTGRES_HOST=localhost
      export POSTGRES_PORT=5432
      export REDIS_HOST=localhost
      export REDIS_PORT=6379
      export KLARTEXT_API_URL=http://localhost:4000
      export KLARTEXT_WEB_URL=http://localhost:3000
    EOS

    # Install environment configuration
    (etc/"klartext").mkpath
    (etc/"klartext/environment").write(env_config)

    # Create setup script
    setup_script = <<~EOS
      #!/bin/bash
      set -e

      echo "Setting up Klartext development environment..."

      # Add Node.js to PATH
      export PATH="#{Formula["node@18"].opt_bin}:$PATH"

      # Verify installations
      echo "Node.js version: $(node --version)"
      echo "npm version: $(npm --version)"
      echo "Git version: $(git --version)"

      # Set up git configuration helpers if not already configured
      if ! git config --global user.name >/dev/null 2>&1; then
        echo "Git user.name not configured. Please run:"
        echo "  git config --global user.name 'Your Name'"
      fi

      if ! git config --global user.email >/dev/null 2>&1; then
        echo "Git user.email not configured. Please run:"
        echo "  git config --global user.email 'your.email@example.com'"
      fi

      # Configure npm for optimal development
      npm config set fund false --location=global
      npm config set audit false --location=global

      echo "System setup complete!"
      echo ""
      echo "Environment configuration available at: #{etc}/klartext/environment"
      echo "To load environment variables, add to your shell profile:"
      echo "  source #{etc}/klartext/environment"
    EOS

    (bin/"klartext-setup").write(setup_script)
    chmod 0755, bin/"klartext-setup"
  end

  def post_install
    # Run the setup script
    system bin/"klartext-setup"

    # Add environment configuration to common shell profiles if they exist
    shell_profiles = [
      "#{ENV["HOME"]}/.zshrc",
      "#{ENV["HOME"]}/.bash_profile",
      "#{ENV["HOME"]}/.bashrc"
    ]

    env_source_line = "source #{etc}/klartext/environment"

    shell_profiles.each do |profile|
      next unless File.exist?(profile)
      next if File.read(profile).include?(env_source_line)

      File.open(profile, "a") do |f|
        f.puts ""
        f.puts "# Klartext Development Environment"
        f.puts env_source_line
      end
      
      puts "Added Klartext environment configuration to #{profile}"
    end
  end

  def caveats
    <<~EOS
      Klartext system setup is complete!

      The following tools are now available:
        • Node.js #{Formula["node@18"].version}
        • npm (comes with Node.js)
        • Git #{Formula["git"].version}
        • curl, wget, jq

      Environment configuration:
        #{etc}/klartext/environment

      To use Node.js from this formula:
        export PATH="#{Formula["node@18"].opt_bin}:$PATH"

      Or add to your shell profile for permanent use:
        echo 'export PATH="#{Formula["node@18"].opt_bin}:$PATH"' >> ~/.zshrc

      Next steps:
        1. Install other Klartext components:
           brew install klartext-services klartext-nginx-config
        2. Restart your terminal or run:
           source ~/.zshrc
        3. Verify setup with:
           klartext-setup
    EOS
  end

  test do
    # Test that our setup script exists and is executable
    assert_predicate bin/"klartext-setup", :exist?
    assert_predicate bin/"klartext-setup", :executable?

    # Test that environment file was created
    assert_predicate etc/"klartext/environment", :exist?

    # Test that marker file exists
    assert_predicate prefix/"installed", :exist?
    assert_equal "klartext-system-setup", File.read(prefix/"installed").strip
  end
end