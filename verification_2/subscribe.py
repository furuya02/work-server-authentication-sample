import paho.mqtt.client as mqtt
import ssl
import signal
import sys


# 設定
ENDPOINT = "mqtt.example.com"
SNI_HOSTNAME = "mqtt.local"
CA_FILE = "certs/ca1/ca.crt"
CLIENT_ID = "subscriber_id"
TOPIC = "test/topic"

# ホスト名検証を無効化する場合は、Falseである必要がある
CHECK_HOSTNAME = True  # False


def on_connect(client, userdata, flags, rc):
    if rc == 0:
        print("Connected successfully")
        # トピックを購読
        client.subscribe(TOPIC)
        print(f"Subscribed to {TOPIC}")
    else:
        print(f"Connection failed with code {rc}")


def on_message(client, userdata, msg):
    print(f"Received message: {msg.payload.decode()} on topic {msg.topic}")


def on_disconnect(client, userdata, rc):
    if rc != 0:
        print(f"Unexpected disconnection (rc: {rc})")


def signal_handler(sig, frame):
    print("\nDisconnecting...")
    client.disconnect()
    sys.exit(0)


# MQTTクライアントの作成
client = mqtt.Client()

# コールバック関数の設定
client.on_connect = on_connect
client.on_message = on_message
client.on_disconnect = on_disconnect

# カスタムSSLコンテキストの作成
ssl_context = ssl.create_default_context()
ssl_context.check_hostname = CHECK_HOSTNAME
ssl_context.verify_mode = ssl.CERT_REQUIRED

# CA証明書の設定
ssl_context.load_verify_locations(cafile=CA_FILE)

# TLS設定
client.tls_set_context(ssl_context)

# 実際の接続先IPアドレスとポート
port = 8883

# Ctrl+Cハンドラの設定
signal.signal(signal.SIGINT, signal_handler)

try:
    # SSLソケットをカスタマイズ
    original_wrap_socket = ssl_context.wrap_socket
    ssl_context.wrap_socket = lambda sock, **kwargs: original_wrap_socket(
        sock, server_hostname=SNI_HOSTNAME  # SNIホスト名を指定
    )

    client.connect(ENDPOINT, port, 60)
    # print(f"Connecting to {ENDPOINT}:{port} with SNI: {SNI_HOSTNAME}")
    print(f"Connecting to {ENDPOINT}:{port}")

    # メッセージループを開始
    client.loop_forever()

except Exception as e:
    print(f"Connection error: {e}")
