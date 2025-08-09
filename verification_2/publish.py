import paho.mqtt.client as mqtt
import ssl

END_POINT = "mqtt.example.com"
SNI_NAME = "mqtt.local"  # SNIに使用するホスト名
CA_FILE = "certs/ca1/ca.crt"
CLIENT_ID = "publisher_id"
TOPIC = "test/topic"
MESSAGE = "Hello"

# ホスト名検証を無効化する場合は、Falseである必要がある
CHECK_HOSTNAME = True  # False


def on_connect(client, userdata, flags, rc):
    if rc == 0:
        print("Connected successfully")
        # メッセージを送信
        client.publish(TOPIC, MESSAGE)
    else:
        print(f"Connection failed with code {rc}")


def on_publish(client, userdata, mid):
    print(f"Message published (mid: {mid})")
    client.disconnect()


# MQTTクライアントの作成
client = mqtt.Client()

# コールバック関数の設定
client.on_connect = on_connect
client.on_publish = on_publish

# カスタムSSLコンテキストの作成
ssl_context = ssl.create_default_context()
ssl_context.check_hostname = CHECK_HOSTNAME  # ホスト名検証を無効化（必要に応じて）
ssl_context.verify_mode = ssl.CERT_REQUIRED  # 証明書検証は有効

# CA証明書の設定
ssl_context.load_verify_locations(cafile=CA_FILE)


# TLS設定（カスタムラップ関数を使用）
client.tls_set_context(ssl_context)

# 実際の接続先IPアドレスとポート
port = 8883

# 接続
try:
    # SSLソケットをカスタマイズしてSNIホスト名を設定
    original_wrap_socket = ssl_context.wrap_socket
    ssl_context.wrap_socket = lambda sock, **kwargs: original_wrap_socket(
        sock, server_hostname=SNI_NAME  # SNIホスト名を指定
    )

    client.connect(END_POINT, port, 60)
    client.loop_forever()

except Exception as e:
    print(f"Connection error: {e}")
