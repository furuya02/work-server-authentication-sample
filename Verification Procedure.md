# Verification Procedure

## 検証１ verification_1

```bash
% cd verification_1
```


### 証明書作成

* certs/ca1 の下に、CA(CA1)とサーバ証明書(CN=mqtt.local)を作成
* サーバ証明書(CN=mqtt.local)は、CA(CA1)で署名


```bash
% chmod +x ./generate_ca_and_cert.sh
% ./generate_ca_and_cert.sh
% tree certs
certs
└── ca1
    ├── ca.crt
    ├── ca.key
    ├── ca.srl
    ├── server.crt
    └── server.key
```

### サーバ起動

* certs/ca1/server.crtで(CN=mqtt.local)mosquittoを起動

```bash
% docker build -t mqtt-server .

% docker images | grep mqtt-server
mqtt-server latest 51e5459a2891 49 seconds ago   10.8MB

% % docker run --rm --name mqtt-server -p 8883:8883 mqtt-server
1754753142: mosquitto version 2.0.22 starting
1754753142: Config loaded from /mosquitto/config/mosquitto.conf.
1754753142: Opening ipv4 listen socket on port 8883.
1754753142: mosquitto version 2.0.22 running
```

### 名前解決

* 127.0.0.1でmqtt.example.comにアクセスでできるように設定する

```
% sudo vi /private/etc/hosts
127.0.0.1 mqtt.example.com
```

```
% ping mqtt.example.com
PING mqtt.example.com (127.0.0.1): 56 data bytes
64 bytes from 127.0.0.1: icmp_seq=0 ttl=64 time=0.078 ms
64 bytes from 127.0.0.1: icmp_seq=1 ttl=64 time=0.071 ms
...
```

### クライアント起動

* Subscriber
```bash
% python3 subscribe.py
Connecting to mqtt.example.com:8883
Connected successfully
Subscribed to test/topic

Received message: Hello on topic test/topic <= 受信したメッセージ
```

* Publisher
```bash
% python3 publish.py
Connected successfully
Message published (mid: 1)
```


## 検証2 verification_2

```bash
% cd verification_2
```


### 証明書作成

* certs/ca1 の下に、CA証明書(CA1)とサーバ証明書(CN=mqtt.local)を作成
* サーバ証明書(CN=mqtt.local)は、CA証明書(CA1)で署名
* certs/ca2 の下に、CA証明書(CA2)とサーバ証明書(CN=mqtt.example.com)を作成
* サーバ証明書(CN=mqtt.example.com)は、CA証明書(CA2)で署名


```bash
% chmod +x ./generate_ca_and_cert.sh
% ./generate_ca_and_cert.sh
% tree certs
certs
├── ca1
│   ├── ca.crt
│   ├── ca.key
│   ├── ca.srl
│   ├── server.crt (CN=mqtt.local)
│   └── server.key
└── ca2
    ├── ca.crt
    ├── ca.key
    ├── ca.srl
    ├── server.crt (CN=mqtt.example.com)
    └── server.key
```

### サーバ起動

* eclipse-mosquitto ポート1884 で、TLSなしのMQTTサーバ
* eclipse-mosquitto ポート1885 で、TLSなしのMQTTサーバ
* haproxy ポート8883で、haproxyプロキシサーバ　TLS終端してSNIに応じて振り分け
 
```bash
% docker compose up -d
[+] Running 2/2
 ✔ Container mosquitto   Running      0.0s
 ✔ Container haproxy-sni  Running.     0.0s

% netstat -atn | grep LISTEN | grep -E "1883|8883"
tcp4    0   0    *.8883    *.*       LISTEN
tcp4    0   0    *.1883    *.*       LISTEN
```

### 名前解決（verification_1と同じ）

* 127.0.0.1でmqtt.example.comにアクセスでできるように設定する

```
% sudo vi /private/etc/hosts
127.0.0.1 mqtt.example.com
```

```
% ping mqtt.example.com
PING mqtt.example.com (127.0.0.1): 56 data bytes
64 bytes from 127.0.0.1: icmp_seq=0 ttl=64 time=0.078 ms
64 bytes from 127.0.0.1: icmp_seq=1 ttl=64 time=0.071 ms
...
```

### クライアント起動

* Subscriber
```bash
% python3 subscribe.py
Connecting to mqtt.example.com:8883
Connected successfully
Subscribed to test/topic

Received message: Hello on topic test/topic <= 受信したメッセージ
```

* Publisher
```bash
% python3 publish.py
Connected successfully
Message published (mid: 1)
```




### サーバ停止
```
% docker compose down
[+] Running 4/4
 ✔ Container haproxy-sni    Removed   0.3s
 ✔ Container mosquitto1     Removed   0.5s
 ✔ Container mosquitto2     Removed   0.6s
 ✔ Network verification_2_mqtt-network  Removed
```

## nginxの動作確認


* SNIに指定した名前の証明書が取得できる

```
% openssl s_client -connect mqtt.example.com:8883 < /dev/null 2>/dev/null | openssl x509 -text

Subject: C=JP, ST=Tokyo, L=Tokyo, O=Test, OU=MQTT, CN=mqtt.example.com

% openssl s_client -connect mqtt.example.com:8883 -servername mqtt.local < /dev/null 2>/dev/null | openssl x509 -text

Subject: C=JP, ST=Tokyo, L=Tokyo, O=Test, OU=MQTT, CN=mqtt.local
```

* SNIでmqtt.localの証明書をダウンロードし、ca1で署名されている(ca2で署名されていない)ことを確認する

```
% echo | openssl s_client -connect mqtt.example.com:8883 -servername mqtt.local 2>/dev/null | openssl x509 -out tmp.crt

% ls -la tmp.crt
-rw-r--r--@ 1 hirauchi.shinichi  staff  1289  8 10 08:37 tmp.crt

% openssl verify -CAfile certs/ca1/ca.crt tmp.crt
tmp.crt: OK

% openssl verify -CAfile certs/ca2/ca.crt tmp.crt
C=JP, ST=Tokyo, L=Tokyo, O=Test, OU=MQTT, CN=mqtt.local
error 20 at 0 depth lookup: unable to get local issuer certificate
error tmp.crt: verification failed

```
