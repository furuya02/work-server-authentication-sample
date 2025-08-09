#!/bin/bash
# Generate CA certificate and server certificate for localhost
# Usage: ./generate_ca_and_cert.sh <workdir>

workdir="certs/ca1"
servername="mqtt.local"

# Create certificates directory
mkdir -p ${workdir}

echo "=== Generating CA Certificate ==="

# Generate CA private key
openssl genrsa -out ${workdir}/ca.key 2048

# Generate CA certificate
openssl req -new -x509 -key ${workdir}/ca.key -out ${workdir}/ca.crt -days 365 \
  -subj "/C=JP/ST=Tokyo/L=Tokyo/O=Test/OU=CA/CN=Test CA"

echo "=== Generating Server Certificate ==="

# Generate server private key
openssl genrsa -out ${workdir}/server.key 2048

# Generate server certificate signing request
openssl req -new -key ${workdir}/server.key -out ${workdir}/server.csr \
  -subj "/C=JP/ST=Tokyo/L=Tokyo/O=Test/OU=MQTT/CN=${servername}}"

# Generate server certificate signed by CA
openssl x509 -req -in ${workdir}/server.csr -CA ${workdir}/ca.crt -CAkey ${workdir}/ca.key \
  -CAcreateserial -out ${workdir}/server.crt -days 365

# Set permissions
chmod 600 ${workdir}/ca.key ${workdir}/server.key
chmod 644 ${workdir}/ca.crt ${workdir}/server.crt

# Clean up CSR
rm ${workdir}/server.csr

echo ""
echo "=== Certificate Generation Complete ==="
echo "CA Certificate: ${workdir}/ca.crt"
echo "CA Private Key: ${workdir}/ca.key"
echo "Server Certificate: ${workdir}/server.crt"
echo "Server Private Key: ${workdir}/server.key"

echo ""
echo "=== CA Certificate Details ==="
openssl x509 -in ${workdir}/ca.crt -subject -noout

echo ""
echo "=== Server Certificate Details ==="
openssl x509 -in ${workdir}/server.crt -subject -noout
openssl x509 -in ${workdir}/server.crt -issuer -noout
echo "  CN: mqtt.local"

echo ""
echo "=== Verification ==="
openssl verify -CAfile ${workdir}/ca.crt ${workdir}/server.crt