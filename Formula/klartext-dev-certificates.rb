class KlartextDevCertificates < Formula
  desc "Development SSL certificates for Klartext development environment"
  homepage "https://github.com/schnaq/homebrew-klartext"
  version "1.0.0"
  license "MIT"

  # This formula doesn't have a source tarball, it generates certificates
  url "https://github.com/schnaq/homebrew-klartext/archive/refs/tags/v#{version}.tar.gz", using: :nounzip
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  depends_on "openssl@3"

  def install
    # Create a marker file to indicate this formula is installed
    (prefix/"installed").write("klartext-dev-certificates")

    # Create certificate management script
    cert_manager = <<~EOS
      #!/bin/bash
      set -e

      SSL_DIR="/usr/local/etc/nginx/ssl"
      CA_DIR="/usr/local/etc/ssl"
      CA_KEY="$CA_DIR/private/klartext-ca.key"
      CA_CERT="$CA_DIR/certs/klartext-ca.crt"
      OPENSSL_CONF="$CA_DIR/openssl.conf"

      # Colors for output
      RED='\\033[0;31m'
      GREEN='\\033[0;32m'
      YELLOW='\\033[1;33m'
      BLUE='\\033[0;34m'
      NC='\\033[0m' # No Color

      print_status() {
          echo -e "${BLUE}[CERTS]${NC} $1"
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

      # Function to create directories
      create_directories() {
          mkdir -p "$SSL_DIR"
          mkdir -p "$CA_DIR/"{certs,private,newcerts}
          chmod 700 "$CA_DIR/private"
          
          if [ ! -f "$CA_DIR/index.txt" ]; then
              touch "$CA_DIR/index.txt"
          fi
          
          if [ ! -f "$CA_DIR/serial" ]; then
              echo "01" > "$CA_DIR/serial"
          fi
      }

      # Function to create OpenSSL configuration
      create_openssl_config() {
          cat > "$OPENSSL_CONF" << 'EOF'
      [ ca ]
      default_ca = CA_default

      [ CA_default ]
      dir = /usr/local/etc/ssl
      certs = $dir/certs
      crl_dir = $dir/crl
      database = $dir/index.txt
      new_certs_dir = $dir/newcerts
      certificate = $dir/certs/klartext-ca.crt
      serial = $dir/serial
      crlnumber = $dir/crlnumber
      crl = $dir/crl.pem
      private_key = $dir/private/klartext-ca.key
      RANDFILE = $dir/private/.rand

      default_days = 365
      default_crl_days = 30
      default_md = sha256
      preserve = no
      policy = policy_match

      [ policy_match ]
      countryName = match
      stateOrProvinceName = match
      organizationName = match
      organizationalUnitName = optional
      commonName = supplied
      emailAddress = optional

      [ req ]
      default_bits = 2048
      default_keyfile = privkey.pem
      distinguished_name = req_distinguished_name
      attributes = req_attributes
      x509_extensions = v3_ca

      [ req_distinguished_name ]
      countryName = Country Name (2 letter code)
      countryName_default = US
      countryName_min = 2
      countryName_max = 2

      stateOrProvinceName = State or Province Name (full name)
      stateOrProvinceName_default = Development

      localityName = Locality Name (eg, city)
      localityName_default = Local

      0.organizationName = Organization Name (eg, company)
      0.organizationName_default = Klartext Development

      organizationalUnitName = Organizational Unit Name (eg, section)
      organizationalUnitName_default = Development CA

      commonName = Common Name (e.g. server FQDN or YOUR name)
      commonName_max = 64

      emailAddress = Email Address
      emailAddress_max = 64

      [ req_attributes ]

      [ v3_ca ]
      subjectKeyIdentifier = hash
      authorityKeyIdentifier = keyid:always,issuer
      basicConstraints = CA:true
      keyUsage = cRLSign, keyCertSign

      [ v3_req ]
      basicConstraints = CA:FALSE
      keyUsage = nonRepudiation, digitalSignature, keyEncipherment
      subjectAltName = @alt_names

      [ alt_names ]
      DNS.1 = klartext.local
      DNS.2 = api.klartext.local
      DNS.3 = admin.klartext.local
      DNS.4 = *.klartext.local
      DNS.5 = localhost
      IP.1 = 127.0.0.1
      IP.2 = ::1
      EOF
      }

      # Function to create Certificate Authority
      create_ca() {
          print_status "Creating Certificate Authority..."
          
          create_directories
          create_openssl_config

          if [ -f "$CA_CERT" ] && [ -f "$CA_KEY" ]; then
              print_success "CA already exists"
              return 0
          fi

          # Generate CA private key
          openssl genrsa -out "$CA_KEY" 4096
          chmod 600 "$CA_KEY"

          # Generate CA certificate
          openssl req -new -x509 -days 3650 -key "$CA_KEY" -out "$CA_CERT" \\
              -config "$OPENSSL_CONF" \\
              -subj "/C=US/ST=Development/L=Local/O=Klartext Development/OU=Development CA/CN=Klartext Development CA"

          print_success "Certificate Authority created"
      }

      # Function to create domain certificate
      create_domain_cert() {
          local domain="klartext.local"
          local key_file="$SSL_DIR/$domain.key"
          local csr_file="$SSL_DIR/$domain.csr"
          local cert_file="$SSL_DIR/$domain.crt"

          print_status "Creating certificate for $domain..."

          if [ -f "$cert_file" ] && [ -f "$key_file" ]; then
              print_success "Certificate for $domain already exists"
              return 0
          fi

          # Generate private key
          openssl genrsa -out "$key_file" 2048
          chmod 600 "$key_file"

          # Generate certificate signing request
          openssl req -new -key "$key_file" -out "$csr_file" \\
              -config "$OPENSSL_CONF" \\
              -subj "/C=US/ST=Development/L=Local/O=Klartext Development/CN=$domain"

          # Generate certificate signed by our CA
          openssl ca -config "$OPENSSL_CONF" -extensions v3_req \\
              -days 365 -in "$csr_file" -out "$cert_file" -batch

          # Clean up CSR
          rm "$csr_file"

          print_success "Certificate for $domain created"
      }

      # Function to install CA in system keychain
      install_ca_keychain() {
          print_status "Installing CA in system keychain..."

          if security find-certificate -c "Klartext Development CA" /Library/Keychains/System.keychain >/dev/null 2>&1; then
              print_success "CA already installed in keychain"
              return 0
          fi

          # Import CA certificate to system keychain
          sudo security add-trusted-cert -d -r trustRoot \\
              -k /Library/Keychains/System.keychain "$CA_CERT"

          print_success "CA installed and trusted in system keychain"
      }

      # Function to verify certificates
      verify_certs() {
          print_status "Verifying certificates..."

          local domain="klartext.local"
          local cert_file="$SSL_DIR/$domain.crt"

          if [ ! -f "$cert_file" ]; then
              print_error "Certificate file not found: $cert_file"
              return 1
          fi

          # Verify certificate against CA
          if openssl verify -CAfile "$CA_CERT" "$cert_file" >/dev/null 2>&1; then
              print_success "Certificate verification passed"
          else
              print_error "Certificate verification failed"
              return 1
          fi

          # Show certificate details
          print_status "Certificate details:"
          openssl x509 -in "$cert_file" -text -noout | grep -E "(Subject:|DNS:|IP Address:)"
      }

      # Function to regenerate all certificates
      regenerate_certs() {
          print_status "Regenerating all certificates..."
          
          # Remove existing certificates
          rm -f "$SSL_DIR"/*.{crt,key,csr}
          rm -f "$CA_CERT" "$CA_KEY"
          rm -f "$CA_DIR/index.txt"*
          rm -f "$CA_DIR/serial"*
          rm -rf "$CA_DIR/newcerts"/*

          # Recreate everything
          create_ca
          create_domain_cert
          install_ca_keychain
          verify_certs
      }

      # Function to list certificates
      list_certs() {
          print_status "Installed certificates:"
          echo
          
          if [ -d "$SSL_DIR" ]; then
              for cert in "$SSL_DIR"/*.crt; do
                  if [ -f "$cert" ]; then
                      local filename=$(basename "$cert")
                      local domain=${filename%.crt}
                      local expiry=$(openssl x509 -in "$cert" -noout -enddate | cut -d= -f2)
                      echo "  $domain -> expires: $expiry"
                  fi
              done
          else
              echo "  No certificates found"
          fi

          echo
          print_status "CA Certificate:"
          if [ -f "$CA_CERT" ]; then
              local ca_expiry=$(openssl x509 -in "$CA_CERT" -noout -enddate | cut -d= -f2)
              echo "  Klartext Development CA -> expires: $ca_expiry"
          else
              echo "  CA not found"
          fi
      }

      # Function to test HTTPS connection
      test_https() {
          local domain=${1:-"klartext.local"}
          print_status "Testing HTTPS connection to $domain..."

          if curl -s --connect-timeout 5 "https://$domain" >/dev/null 2>&1; then
              print_success "HTTPS connection to $domain successful"
          else
              print_warning "HTTPS connection to $domain failed (this is normal if the service isn't running)"
          fi
      }

      # Main command dispatcher
      case "$1" in
          create)
              create_ca
              create_domain_cert
              install_ca_keychain
              verify_certs
              ;;
          verify)
              verify_certs
              ;;
          regenerate)
              regenerate_certs
              ;;
          list)
              list_certs
              ;;
          test)
              test_https "$2"
              ;;
          *)
              echo "Usage: klartext-certs {create|verify|regenerate|list|test [domain]}"
              echo
              echo "Commands:"
              echo "  create        Create CA and domain certificates"
              echo "  verify        Verify existing certificates"
              echo "  regenerate    Regenerate all certificates"
              echo "  list          List installed certificates"
              echo "  test [domain] Test HTTPS connection (default: klartext.local)"
              exit 1
              ;;
      esac
    EOS

    (bin/"klartext-certs").write(cert_manager)
    chmod 0755, bin/"klartext-certs"
  end

  def post_install
    # Create certificates
    system bin/"klartext-certs", "create"

    puts ""
    puts "Development certificates created!"
    puts ""
    puts "The following certificates are now available:"
    puts "  • Klartext Development CA (trusted in system)"
    puts "  • klartext.local (with SAN for *.klartext.local)"
    puts "  • Covers api.klartext.local and admin.klartext.local"
    puts ""
    puts "Test HTTPS connection:"
    puts "  klartext-certs test klartext.local"
  end

  def caveats
    <<~EOS
      Development SSL certificates are ready!

      Certificates installed:
        • CA Certificate: /usr/local/etc/ssl/certs/klartext-ca.crt
        • Domain Certificate: /usr/local/etc/nginx/ssl/klartext.local.crt
        • Private Key: /usr/local/etc/nginx/ssl/klartext.local.key

      Domains covered:
        • klartext.local
        • api.klartext.local  
        • admin.klartext.local
        • *.klartext.local (wildcard)
        • localhost
        • 127.0.0.1

      Management commands:
        klartext-certs create        Create certificates
        klartext-certs verify        Verify certificates
        klartext-certs regenerate    Regenerate all certificates
        klartext-certs list          List certificates
        klartext-certs test [domain] Test HTTPS connection

      The Certificate Authority has been added to your system keychain
      and is trusted for SSL/TLS connections.

      If you encounter browser warnings:
        1. Clear your browser's SSL cache
        2. Restart your browser
        3. Check certificate details in browser
        4. Regenerate certificates if needed: klartext-certs regenerate

      Note: Certificates are valid for 365 days and will need renewal.
    EOS
  end

  test do
    # Test that our certificate manager script exists and is executable
    assert_predicate bin/"klartext-certs", :exist?
    assert_predicate bin/"klartext-certs", :executable?

    # Test that marker file exists
    assert_predicate prefix/"installed", :exist?
    assert_equal "klartext-dev-certificates", File.read(prefix/"installed").strip
  end
end