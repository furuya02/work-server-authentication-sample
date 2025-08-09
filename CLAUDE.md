# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a work server authentication sample demonstrating MQTT server TLS/SSL certificate authentication using different Certificate Authorities (CAs) and Server Name Indication (SNI). The project contains two verification scenarios that test different MQTT server configurations with TLS certificate authentication.

## Common Development Commands

### Verification 1 (Single CA with Docker)
```bash
cd verification_1
chmod +x ./generate_ca_and_cert.sh
./generate_ca_and_cert.sh                    # Generate CA1 certificates
docker build -t mqtt-server .                # Build MQTT server image
docker run --rm --name mqtt-server -p 8883:8883 mqtt-server  # Run MQTT server
python3 subscribe.py                         # Run subscriber client
python3 publish.py                           # Run publisher client
```

### Verification 2 (Multi-CA with Docker Compose and Nginx)
```bash
cd verification_2
chmod +x ./generate_ca_and_cert.sh
./generate_ca_and_cert.sh                    # Generate CA1 and CA2 certificates
docker compose up -d                         # Start services (mosquitto + nginx)
docker compose down                          # Stop services
python3 subscribe.py                         # Run subscriber client
python3 publish.py                           # Run publisher client
```

### Certificate Management
```bash
# View certificate details
openssl x509 -in certs/ca1/server.crt -text -noout
openssl x509 -in certs/ca2/server.crt -text -noout

# Verify certificate chain
openssl verify -CAfile certs/ca1/ca.crt certs/ca1/server.crt
openssl verify -CAfile certs/ca2/ca.crt certs/ca2/server.crt

# Test SNI certificate retrieval
openssl s_client -connect mqtt.example.com:8883 -servername mqtt.local < /dev/null
openssl s_client -connect mqtt.example.com:8883 -servername mqtt.example.com < /dev/null
```

## Architecture Overview

### Verification 1: Single CA Direct MQTT Connection
- **MQTT Server**: Direct eclipse-mosquitto container with TLS on port 8883
- **Certificate Authority**: Single CA1 that signs server certificate for CN=mqtt.local
- **Client Connection**: Python MQTT clients connect directly to TLS-enabled mosquitto
- **Authentication**: Server certificate verification using CA1

### Verification 2: Multi-CA with SNI Proxy
- **Proxy Layer**: Nginx stream proxy handling SNI-based certificate selection on port 8883
- **Backend MQTT**: Plain MQTT mosquitto on port 1883 (TLS terminated at proxy)
- **Certificate Authorities**: 
  - CA1: Signs certificate for CN=mqtt.local
  - CA2: Signs certificate for CN=mqtt.example.com
- **SNI Routing**: Nginx selects appropriate certificate based on client's SNI extension
- **Client Connection**: Python MQTT clients connect to nginx proxy which forwards to mosquitto

### Key Files

#### Verification 1
- `verification_1/Dockerfile`: Builds mosquitto container with TLS certificates
- `verification_1/mosquitto.conf`: MQTT broker configuration with TLS settings
- `verification_1/generate_ca_and_cert.sh`: Generates CA1 and server certificate for mqtt.local

#### Verification 2  
- `verification_2/docker-compose.yml`: Orchestrates mosquitto and nginx containers
- `verification_2/nginx.conf`: Stream proxy configuration with SNI-based certificate selection
- `verification_2/generate_ca_and_cert.sh`: Generates CA1/CA2 and respective server certificates

#### Common Client Code
- `publish.py`: MQTT publisher client with configurable CA certificate validation
- `subscribe.py`: MQTT subscriber client with configurable CA certificate validation

Both Python clients support:
- Custom SSL context configuration
- CA certificate validation
- Hostname verification control
- SNI hostname specification (commented out by default)

## Prerequisites

Before running either verification:
1. Add hostname resolution: `echo "127.0.0.1 mqtt.example.com" | sudo tee -a /etc/hosts`
2. Ensure Docker and Python 3 with paho-mqtt library are installed
3. Generate certificates using the provided scripts before starting servers