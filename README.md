# MQTTサーバー認証サンプル

このプロジェクトは、異なる認証局（CA）とServer Name Indication（SNI）を使用したMQTTサーバーのTLS/SSL証明書認証を実演します。TLS証明書認証を使用した異なるMQTTサーバー設定をテストする2つの検証シナリオが含まれています。

## 概要

このサンプルは、MQTTサーバー認証への2つの異なるアプローチを提供します：

1. **検証1**: 単一の認証局を使用したMQTTサーバーへの直接TLS接続
2. **検証2**: 複数の認証局をサポートするNginxプロキシを通じたSNIベースの証明書選択

## 前提条件

- Docker と Docker Compose
- Python 3 と `paho-mqtt` ライブラリ
- OpenSSL（証明書操作用）

### セットアップ

テスト用のホスト名解決を追加：
```bash
echo "127.0.0.1 mqtt.example.com" | sudo tee -a /etc/hosts
```

## 検証1: 単一CAによる直接MQTT接続

このシナリオは、単一の認証局を使用したシンプルなTLS対応MQTTサーバーを実演します。

### アーキテクチャ
- ポート8883でTLSを使用するEclipse Mosquitto MQTTブローカー
- `mqtt.local`用のサーバー証明書を発行する単一CA（CA1）
- TLS対応ブローカーへの直接クライアント接続

### クイックスタート

```bash
cd verification_1

# 証明書生成
chmod +x ./generate_ca_and_cert.sh
./generate_ca_and_cert.sh

# MQTTサーバーのビルドと実行
docker build -t mqtt-server .
docker run --rm --name mqtt-server -p 8883:8883 mqtt-server
```

### テスト

別々のターミナルで：

```bash
# ターミナル1: Subscriber開始
python3 subscribe.py

# ターミナル2: メッセージ送信
python3 publish.py
```

## 検証2: SNIプロキシによるマルチCA

このシナリオは、Nginxストリームプロキシを通じた複数の認証局を使用するSNIベースの証明書選択を実演します。

### アーキテクチャ
- ポート8883でTLS終端を処理するNginxストリームプロキシ
- Eclipse Mosquitto MQTTブローカー（平文TCP）ポート1883
- 2つのCA：
  - CA1: `mqtt.local`用の証明書を発行
  - CA2: `mqtt.example.com`用の証明書を発行
- プロキシレイヤーでのSNIベースの証明書選択

### クイックスタート

```bash
cd verification_2

# 両方のCA用の証明書生成
chmod +x ./generate_ca_and_cert.sh
./generate_ca_and_cert.sh

# サービス開始
docker compose up -d
```

### テスト

別々のターミナルで：

```bash
# ターミナル1: Subscriber開始
python3 subscribe.py

# ターミナル2: メッセージ送信
python3 publish.py
```

### クリーンアップ

```bash
docker compose down
```

## 証明書の検証

### 証明書詳細の表示

```bash
# CA1証明書
openssl x509 -in verification_1/certs/ca1/ca.crt -text -noout
openssl x509 -in verification_1/certs/ca1/server.crt -text -noout

# CA2証明書（verification_2のみ）
openssl x509 -in verification_2/certs/ca2/ca.crt -text -noout
openssl x509 -in verification_2/certs/ca2/server.crt -text -noout
```

### SNI証明書選択のテスト（検証2）

```bash
# mqtt.example.com用の証明書要求（CA2証明書が返されるはず）
openssl s_client -connect mqtt.example.com:8883 -servername mqtt.example.com < /dev/null 2>/dev/null | openssl x509 -text

# mqtt.local用の証明書要求（CA1証明書が返されるはず）
openssl s_client -connect mqtt.example.com:8883 -servername mqtt.local < /dev/null 2>/dev/null | openssl x509 -text
```

### 証明書チェーンの検証

```bash
# CA1証明書チェーンの検証
openssl verify -CAfile verification_1/certs/ca1/ca.crt verification_1/certs/ca1/server.crt

# CA2証明書チェーンの検証
openssl verify -CAfile verification_2/certs/ca2/ca.crt verification_2/certs/ca2/server.crt
```

## クライアント設定

両方の検証シナリオには、設定可能なSSL設定を持つPython MQTTクライアント（`publish.py`と`subscribe.py`）が含まれています：

- **CA証明書検証**: サーバー検証用の特定のCA証明書ファイルを使用
- **ホスト名検証**: `CHECK_HOSTNAME`設定で有効/無効化可能
- **SNIサポート**: テスト用のコメントアウトされたSNIホスト名設定が利用可能

## 主要ファイル

### 検証1
- `Dockerfile`: TLS証明書付きMQTTサーバーコンテナのビルド
- `mosquitto.conf`: TLS設定を含むMQTTブローカー設定
- `generate_ca_and_cert.sh`: CA1用証明書生成スクリプト

### 検証2
- `docker-compose.yml`: マルチコンテナオーケストレーション（mosquitto + nginx）
- `nginx.conf`: SNIベース証明書選択を含むストリームプロキシ設定
- `generate_ca_and_cert.sh`: CA1とCA2用の証明書生成スクリプト

### 共通
- `publish.py`: MQTT Publisher クライアント
- `subscribe.py`: MQTT Subscriber クライアント

## トラブルシューティング

1. **証明書エラー**: サーバー開始前に証明書が生成されていることを確認
2. **接続拒否**: サーバーが稼働中でポートがブロックされていないことを確認
3. **ホスト名解決**: `mqtt.example.com`の`/etc/hosts`エントリを確認
4. **Python依存関係**: `pip install paho-mqtt`でpaho-mqttをインストール

## ライセンス

MIT License - 詳細はLICENSEファイルを参照してください。