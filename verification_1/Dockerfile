FROM eclipse-mosquitto:latest

# Copy configuration and certificates
COPY mosquitto.conf /mosquitto/config/mosquitto.conf
COPY certs/ /mosquitto/config/certs/

# Set proper permissions
RUN chmod 644 /mosquitto/config/certs/ca1/server.crt && \
    chmod 600 /mosquitto/config/certs/ca1/server.key

# Expose the MQTT port
EXPOSE 8883

# Run mosquitto with our configuration
CMD ["mosquitto", "-c", "/mosquitto/config/mosquitto.conf"]