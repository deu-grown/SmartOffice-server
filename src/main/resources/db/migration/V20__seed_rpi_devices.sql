-- ============================================================
-- SmartOffice — V20 RPi 통합 데몬용 device 시드
-- 목적: 기존 시드의 device "구멍" 2개를 메워 RPi end-to-end 정합화
--   · CO2     = 업링크 구멍 (대시보드는 'CO2'를 조회하나 device 부재 → recordLog DEVICE_NOT_FOUND)
--   · DOOR_LOCK = 다운링크 구멍 (솔레노이드 원격제어 대상 device 부재)
-- 주의: prod 영향 없도록 INSERT IGNORE + 고정 ID 사용 (기존 시드 패턴 동일)
-- enum/DDL 변경 불필요: device_type 은 VARCHAR(20) 자유 문자열, DOOR_LOCK 은 ControlCommandType enum 기존 값.
--
-- [의도된 결정] CO2·DOOR_LOCK device 는 데모 재현성을 위해 시드로 고정 등록(13/14).
--   장비 CRUD API 존재하나 로컬 재구축이 잦아 시드 선택. AWS 고정환경 이전 시 CRUD 등록으로 전환 가능.
-- ============================================================

-- CO2 센서 (zone 5 개발팀 좌석 — 이미 온도 dev3 / 습도 dev4 보유)
--   devices_id=13 은 RPi 데몬 config 의 co2 deviceId 와 반드시 일치. 한쪽만 바꾸지 말 것.
INSERT IGNORE INTO devices (devices_id, zone_id, device_name, device_type, serial_number, mqtt_topic, device_status, created_at, updated_at)
VALUES
    (13, 5, '개발팀 좌석 CO2센서', 'CO2', 'SN-CO2-001', 'smartoffice/5/co2', 'ACTIVE', NOW(), NOW());

-- 도어락 솔레노이드 (zone 2 회의실A — NFC 도어 dev1 / 조명 dev21~23 과 동일 구역)
--   제어는 zone command 토픽(smartoffice/2/command) 경유 — LIGHT 시드와 동일 패턴.
--   devices_id=14 는 RPi 데몬 config 의 solenoid deviceId 와 반드시 일치. 한쪽만 바꾸지 말 것.
INSERT IGNORE INTO devices (devices_id, zone_id, device_name, device_type, serial_number, mqtt_topic, device_status, created_at, updated_at)
VALUES
    (14, 2, '회의실A 도어락', 'DOOR_LOCK', 'SN-DOOR-001', 'smartoffice/2/command', 'ACTIVE', NOW(), NOW());
