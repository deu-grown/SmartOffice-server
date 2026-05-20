package com.grown.smartoffice.config;

import com.grown.smartoffice.domain.accesslog.mqtt.AccessLogMqttListener;
import com.grown.smartoffice.domain.sensor.mqtt.SensorMqttListener;
import jakarta.annotation.PreDestroy;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.eclipse.paho.client.mqttv3.*;
import org.eclipse.paho.client.mqttv3.persist.MemoryPersistence;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.util.UUID;
import java.util.concurrent.atomic.AtomicBoolean;

@Slf4j
@Configuration
@ConditionalOnProperty(name = "mqtt.enabled", havingValue = "true")
@RequiredArgsConstructor
public class MqttConfig {

    @Value("${mqtt.broker-url}")
    private String brokerUrl;

    @Value("${mqtt.client-id:smartoffice-server}")
    private String baseClientId;

    @Value("${mqtt.username:}")
    private String username;

    @Value("${mqtt.password:}")
    private String password;

    @Value("${mqtt.topic.access:smartoffice/+/access}")
    private String accessTopic;

    @Value("${mqtt.topic.sensor:smartoffice/+/sensor}")
    private String sensorTopic;

    private final AccessLogMqttListener accessLogMqttListener;
    private final SensorMqttListener sensorMqttListener;

    // 컨테이너 종료 단계에서 발생하는 connectionLost 를 노이즈로 분류하기 위한 플래그
    private final AtomicBoolean shuttingDown = new AtomicBoolean(false);

    // @PreDestroy 에서 단일 책임으로 cleanup 하기 위해 보관
    private MqttClient mqttClient;

    // destroyMethod="" 로 컨테이너 자동 close 추론을 끄고, @PreDestroy 에서 disconnect→close 를 try-finally 로 보장
    @Bean(destroyMethod = "")
    public MqttClient mqttClient() throws MqttException {
        // DevTools restart 또는 동시 실행 시 동일 client-id 충돌(session taken over) 무한 루프 방지
        String clientId = baseClientId + "-" + UUID.randomUUID().toString().substring(0, 8);
        log.info("[MQTT] Client ID 확정: {}", clientId);

        MqttClient client = new MqttClient(brokerUrl, clientId, new MemoryPersistence());

        MqttConnectOptions options = new MqttConnectOptions();
        options.setCleanSession(true);
        options.setAutomaticReconnect(true);
        options.setConnectionTimeout(10);
        options.setKeepAliveInterval(60);
        // 기본 128초는 너무 길어 운영 회복 지연 위험. 30초로 상한 단축
        options.setMaxReconnectDelay(30_000);
        if (username != null && !username.isBlank()) {
            options.setUserName(username);
            options.setPassword(password.toCharArray());
        }

        final String[] topics = new String[]{accessTopic, sensorTopic};
        final int[] qos = new int[]{1, 1};

        client.setCallback(new MqttCallbackExtended() {
            @Override
            public void connectComplete(boolean reconnect, String serverURI) {
                // cleanSession=true 이므로 재연결 시 broker 측 구독 상태가 초기화됨 → 매번 재구독 필요
                try {
                    client.subscribe(topics, qos);
                    if (reconnect) {
                        log.info("[MQTT] 재연결 완료, 토픽 재구독: {}, {}", accessTopic, sensorTopic);
                    } else {
                        log.info("[MQTT] 연결 완료, 토픽 구독: {}, {}", accessTopic, sensorTopic);
                    }
                } catch (MqttException e) {
                    log.error("[MQTT] 토픽 구독 실패: {}", e.getMessage(), e);
                }
            }

            @Override
            public void connectionLost(Throwable cause) {
                if (shuttingDown.get()) {
                    log.debug("[MQTT] 종료 중 연결 끊김(정상): {}", cause.getMessage());
                } else {
                    log.warn("[MQTT] 연결 끊김: {}", cause.getMessage());
                }
            }

            @Override
            public void messageArrived(String topic, MqttMessage message) {
                String payload = new String(message.getPayload());
                if (isMatch(accessTopic, topic)) {
                    accessLogMqttListener.onMessage(topic, payload);
                } else if (isMatch(sensorTopic, topic)) {
                    sensorMqttListener.onMessage(topic, payload);
                }
            }

            @Override
            public void deliveryComplete(IMqttDeliveryToken token) {}
        });

        client.connect(options);
        // 구독은 connectComplete 콜백(reconnect=false 포함) 에서 일괄 수행 → 별도 호출 불필요
        this.mqttClient = client;

        return client;
    }

    @PreDestroy
    public void shutdown() {
        shuttingDown.set(true);
        if (mqttClient == null) {
            return;
        }
        try {
            if (mqttClient.isConnected()) {
                mqttClient.disconnect();
                log.info("[MQTT] disconnect 완료");
            }
        } catch (MqttException e) {
            log.warn("[MQTT] disconnect 중 예외 (close 는 계속 시도): {}", e.getMessage());
        } finally {
            try {
                mqttClient.close();
                log.info("[MQTT] close 완료");
            } catch (MqttException e) {
                log.warn("[MQTT] close 중 예외: {}", e.getMessage());
            }
        }
    }

    private boolean isMatch(String pattern, String topic) {
        // + 와일드카드(단일 레벨) 매칭 — smartoffice/+/access → smartoffice/room1/access
        String regex = pattern.replace("+", "[^/]+").replace("#", ".*");
        return topic.matches(regex);
    }
}
