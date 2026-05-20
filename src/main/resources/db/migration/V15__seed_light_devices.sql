-- ============================================================
-- SmartOffice — V15 조명 장치 시드 (control 도메인 LIGHT 명령 대상)
-- 생성일: 2026-05-19
-- 목적:
--   기존 시드에는 LIGHT 타입 devices 가 한 대도 없어, 조명 제어 명령
--   (POST /api/v1/controls, command=LIGHT)의 대상 장치가 부재했다.
--   사람이 상주하는 회의실·작업공간·휴게공간(AREA·ROOM)에 조명 장치를
--   구역별 3~5대씩 추가한다.
-- 비고:
--   - 모두 실제 IoT 장치가 아닌 시연용 더미 — device_name 에 "(더미)" 표기.
--   - device_type='LIGHT' → DeviceService.getTopicSuffix() 가 'command'
--     접미사로 매핑하므로 mqtt_topic 은 smartoffice/{zoneId}/command.
--   - 한 구역의 조명들은 같은 command 토픽을 공유하고, 페이로드의
--     deviceId 로 개별 식별한다 (mqtt_topic 은 UNIQUE 아님).
--   - FLOOR 컨테이너 구역(1·3·6)과 주차 구역(8·9)은 제외.
--   - devices_id 21~55 (기존 시드 1~20 다음), serial SN-LIGHT-001~035.
-- ============================================================

INSERT IGNORE INTO devices (devices_id, zone_id, device_name, device_type, serial_number,
                            mqtt_topic, device_status, created_at, updated_at)
VALUES
    -- 회의실A (zone 2, 1층 소회의실) — 3대
    (21, 2, '회의실A 조명-1 (더미)', 'LIGHT', 'SN-LIGHT-001', 'smartoffice/2/command', 'ACTIVE', NOW(), NOW()),
    (22, 2, '회의실A 조명-2 (더미)', 'LIGHT', 'SN-LIGHT-002', 'smartoffice/2/command', 'ACTIVE', NOW(), NOW()),
    (23, 2, '회의실A 조명-3 (더미)', 'LIGHT', 'SN-LIGHT-003', 'smartoffice/2/command', 'ACTIVE', NOW(), NOW()),

    -- 회의실B (zone 4, 2층 대회의실) — 5대
    (24, 4, '회의실B 조명-1 (더미)', 'LIGHT', 'SN-LIGHT-004', 'smartoffice/4/command', 'ACTIVE', NOW(), NOW()),
    (25, 4, '회의실B 조명-2 (더미)', 'LIGHT', 'SN-LIGHT-005', 'smartoffice/4/command', 'ACTIVE', NOW(), NOW()),
    (26, 4, '회의실B 조명-3 (더미)', 'LIGHT', 'SN-LIGHT-006', 'smartoffice/4/command', 'ACTIVE', NOW(), NOW()),
    (27, 4, '회의실B 조명-4 (더미)', 'LIGHT', 'SN-LIGHT-007', 'smartoffice/4/command', 'ACTIVE', NOW(), NOW()),
    (28, 4, '회의실B 조명-5 (더미)', 'LIGHT', 'SN-LIGHT-008', 'smartoffice/4/command', 'ACTIVE', NOW(), NOW()),

    -- 개발팀 좌석 (zone 5, 2층 개발팀 공간) — 5대
    (29, 5, '개발팀 좌석 조명-1 (더미)', 'LIGHT', 'SN-LIGHT-009', 'smartoffice/5/command', 'ACTIVE', NOW(), NOW()),
    (30, 5, '개발팀 좌석 조명-2 (더미)', 'LIGHT', 'SN-LIGHT-010', 'smartoffice/5/command', 'ACTIVE', NOW(), NOW()),
    (31, 5, '개발팀 좌석 조명-3 (더미)', 'LIGHT', 'SN-LIGHT-011', 'smartoffice/5/command', 'ACTIVE', NOW(), NOW()),
    (32, 5, '개발팀 좌석 조명-4 (더미)', 'LIGHT', 'SN-LIGHT-012', 'smartoffice/5/command', 'ACTIVE', NOW(), NOW()),
    (33, 5, '개발팀 좌석 조명-5 (더미)', 'LIGHT', 'SN-LIGHT-013', 'smartoffice/5/command', 'ACTIVE', NOW(), NOW()),

    -- 서버실 (zone 7, 3층 서버실) — 3대
    (34, 7, '서버실 조명-1 (더미)', 'LIGHT', 'SN-LIGHT-014', 'smartoffice/7/command', 'ACTIVE', NOW(), NOW()),
    (35, 7, '서버실 조명-2 (더미)', 'LIGHT', 'SN-LIGHT-015', 'smartoffice/7/command', 'ACTIVE', NOW(), NOW()),
    (36, 7, '서버실 조명-3 (더미)', 'LIGHT', 'SN-LIGHT-016', 'smartoffice/7/command', 'ACTIVE', NOW(), NOW()),

    -- 회의실 C (zone 10, 2층 소회의실) — 3대
    (37, 10, '회의실 C 조명-1 (더미)', 'LIGHT', 'SN-LIGHT-017', 'smartoffice/10/command', 'ACTIVE', NOW(), NOW()),
    (38, 10, '회의실 C 조명-2 (더미)', 'LIGHT', 'SN-LIGHT-018', 'smartoffice/10/command', 'ACTIVE', NOW(), NOW()),
    (39, 10, '회의실 C 조명-3 (더미)', 'LIGHT', 'SN-LIGHT-019', 'smartoffice/10/command', 'ACTIVE', NOW(), NOW()),

    -- 회의실 D (zone 11, 2층 화상회의실) — 4대
    (40, 11, '회의실 D 조명-1 (더미)', 'LIGHT', 'SN-LIGHT-020', 'smartoffice/11/command', 'ACTIVE', NOW(), NOW()),
    (41, 11, '회의실 D 조명-2 (더미)', 'LIGHT', 'SN-LIGHT-021', 'smartoffice/11/command', 'ACTIVE', NOW(), NOW()),
    (42, 11, '회의실 D 조명-3 (더미)', 'LIGHT', 'SN-LIGHT-022', 'smartoffice/11/command', 'ACTIVE', NOW(), NOW()),
    (43, 11, '회의실 D 조명-4 (더미)', 'LIGHT', 'SN-LIGHT-023', 'smartoffice/11/command', 'ACTIVE', NOW(), NOW()),

    -- 회의실 E (zone 12, 3층 임원 회의실) — 4대
    (44, 12, '회의실 E 조명-1 (더미)', 'LIGHT', 'SN-LIGHT-024', 'smartoffice/12/command', 'ACTIVE', NOW(), NOW()),
    (45, 12, '회의실 E 조명-2 (더미)', 'LIGHT', 'SN-LIGHT-025', 'smartoffice/12/command', 'ACTIVE', NOW(), NOW()),
    (46, 12, '회의실 E 조명-3 (더미)', 'LIGHT', 'SN-LIGHT-026', 'smartoffice/12/command', 'ACTIVE', NOW(), NOW()),
    (47, 12, '회의실 E 조명-4 (더미)', 'LIGHT', 'SN-LIGHT-027', 'smartoffice/12/command', 'ACTIVE', NOW(), NOW()),

    -- 휴게실 (zone 13, 2층 직원 휴게 공간) — 3대
    (48, 13, '휴게실 조명-1 (더미)', 'LIGHT', 'SN-LIGHT-028', 'smartoffice/13/command', 'ACTIVE', NOW(), NOW()),
    (49, 13, '휴게실 조명-2 (더미)', 'LIGHT', 'SN-LIGHT-029', 'smartoffice/13/command', 'ACTIVE', NOW(), NOW()),
    (50, 13, '휴게실 조명-3 (더미)', 'LIGHT', 'SN-LIGHT-030', 'smartoffice/13/command', 'ACTIVE', NOW(), NOW()),

    -- 카페 라운지 (zone 14, 3층 카페 라운지) — 5대
    (51, 14, '카페 라운지 조명-1 (더미)', 'LIGHT', 'SN-LIGHT-031', 'smartoffice/14/command', 'ACTIVE', NOW(), NOW()),
    (52, 14, '카페 라운지 조명-2 (더미)', 'LIGHT', 'SN-LIGHT-032', 'smartoffice/14/command', 'ACTIVE', NOW(), NOW()),
    (53, 14, '카페 라운지 조명-3 (더미)', 'LIGHT', 'SN-LIGHT-033', 'smartoffice/14/command', 'ACTIVE', NOW(), NOW()),
    (54, 14, '카페 라운지 조명-4 (더미)', 'LIGHT', 'SN-LIGHT-034', 'smartoffice/14/command', 'ACTIVE', NOW(), NOW()),
    (55, 14, '카페 라운지 조명-5 (더미)', 'LIGHT', 'SN-LIGHT-035', 'smartoffice/14/command', 'ACTIVE', NOW(), NOW());
