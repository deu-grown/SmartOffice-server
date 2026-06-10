-- ============================================================
-- SmartOffice - V21 RPi CO2 / DOOR_LOCK device id 충돌 교정
--
-- 배경: V20 은 CO2=13 / DOOR_LOCK=14 로 INSERT IGNORE 했으나, 두 id 는
--       이미 지하1 주차 초음파 더미(devices_id 13,14)가 선점하고 있어
--       INSERT IGNORE 가 통째로 무시되었다. 그 결과 CO2 센서/DOOR_LOCK
--       device 가 DB 에 등록되지 않아 다음이 발생:
--         1) CO2 업링크: SensorService 가 "장치 13가 구역 5에 속하지 않음"
--            (zone8 주차 device 와 topic zone5 불일치) -> INVALID_INPUT 거부
--         2) DOOR_LOCK 다운링크: 제어 대상 device 부재 -> 원격 도어 제어 불가
--
-- 조치: 비어있는 id(56,57)로 재등록한다.
--       RPi 데몬 config 의 co2.device_id=56 / solenoid_device_id=57 과 반드시 일치.
--       한쪽만 바꾸지 말 것.
--
-- 주의: V20 은 이미 적용 이력이 있어 수정 불가(Flyway 체크섬) -> 신규 V21 로 교정.
--       INSERT IGNORE 라 수동 선반영/재실행 환경에서도 안전(중복 시 no-op).
-- ============================================================

-- CO2 센서 (zone 5 개발팀 좌석 - 온도 dev3 / 습도 dev4 와 동일 구역)
INSERT IGNORE INTO devices (devices_id, zone_id, device_name, device_type, serial_number, mqtt_topic, device_status, created_at, updated_at)
VALUES
    (56, 5, '개발팀 좌석 CO2센서', 'CO2', 'SN-CO2-001', 'smartoffice/5/co2', 'ACTIVE', NOW(), NOW());

-- 도어락 솔레노이드 (zone 2 회의실A - NFC 도어 dev1 / 조명 dev21~23 과 동일 구역)
--   제어는 zone command 토픽(smartoffice/2/command) 경유 - LIGHT 시드와 동일 패턴.
INSERT IGNORE INTO devices (devices_id, zone_id, device_name, device_type, serial_number, mqtt_topic, device_status, created_at, updated_at)
VALUES
    (57, 2, '회의실A 도어락', 'DOOR_LOCK', 'SN-DOOR-001', 'smartoffice/2/command', 'ACTIVE', NOW(), NOW());
