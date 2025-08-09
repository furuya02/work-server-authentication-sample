#!/bin/bash
# Generate CA certificate and server certificate for localhost
# Usage: ./generate_ca_and_cert.sh <workdir>

generate_certificates() {
  local workdir=$1
  local servername=$2
  local ca_name=$3
  
  # Create certificates directory
  mkdir -p ${workdir}

  echo "=== Generating CA Certificate for ${workdir} ==="

  # Generate CA private key
  openssl genrsa -out ${workdir}/ca.key 2048

  # Generate CA certificate
  openssl req -new -x509 -key ${workdir}/ca.key -out ${workdir}/ca.crt -days 365 \
    -subj "/C=JP/ST=Tokyo/L=Tokyo/O=Test/OU=CA/CN=${ca_name}"

  echo "=== Generating Server Certificate for ${servername} ==="

  # Generate server private key
  openssl genrsa -out ${workdir}/server.key 2048

  # Generate server certificate signing request
  openssl req -new -key ${workdir}/server.key -out ${workdir}/server.csr \
    -subj "/C=JP/ST=Tokyo/L=Tokyo/O=Test/OU=MQTT/CN=${servername}"

  # Generate server certificate signed by CA
  openssl x509 -req -in ${workdir}/server.csr -CA ${workdir}/ca.crt -CAkey ${workdir}/ca.key \
    -CAcreateserial -out ${workdir}/server.crt -days 365

  # Set permissions
  chmod 600 ${workdir}/ca.key ${workdir}/server.key
  chmod 644 ${workdir}/ca.crt ${workdir}/server.crt

  # Clean up CSR
  rm ${workdir}/server.csr

  echo ""
  echo "=== Certificate Generation Complete for ${workdir} ==="
  echo "CA Certificate: ${workdir}/ca.crt"
  echo "CA Private Key: ${workdir}/ca.key"
  echo "Server Certificate: ${workdir}/server.crt"
  echo "Server Private Key: ${workdir}/server.key"

  echo ""
  echo "=== CA Certificate Details for ${workdir} ==="
  openssl x509 -in ${workdir}/ca.crt -subject -noout

  echo ""
  echo "=== Server Certificate Details for ${servername} ==="
  openssl x509 -in ${workdir}/server.crt -subject -noout
  openssl x509 -in ${workdir}/server.crt -issuer -noout
  echo "  CN: ${servername}"

  echo ""
  echo "=== Verification for ${workdir} ==="
  openssl verify -CAfile ${workdir}/ca.crt ${workdir}/server.crt
  echo ""
}

# Configuration array (workdir servername)
configs=(
  "certs/ca1 mqtt.local Test CA1"
  "certs/ca2 mqtt.example.com Test CA2"
)

# Generate certificates for each configuration
for config in "${configs[@]}"; do
  read -r workdir servername ca_name <<< "$config"
  generate_certificates "$workdir" "$servername" "$ca_name"
done
