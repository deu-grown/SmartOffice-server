-- ============================================================
-- SmartOffice — V16 시드 데이터 더미 표기 통일
-- 생성일: 2026-05-19
-- 목적:
--   V2·V3·V5·V7·V8 에서 시드된 마스터성 데이터(부서·사용자·구역·장비·
--   자산·예약)는 모두 실제 운영 데이터가 아닌 시연용 더미다.
--   각 테이블의 표시 이름 컬럼 끝에 " (더미)" 를 덧붙여, 웹/앱 화면과
--   시연 시 더미임을 한눈에 식별할 수 있게 한다.
-- 비고:
--   - 적용 완료된 V2~V8 을 직접 수정하면 Flyway 체크섬이 깨지므로,
--     별도 마이그레이션에서 UPDATE 로 처리한다.
--   - 표시 이름 컬럼만 대상으로 한다. UNIQUE 식별자(employee_number,
--     employee_email, asset_number, card_uid, serial_number)와
--     좌표·코드성 값은 형식·정합성 보존을 위해 건드리지 않는다.
--   - attendance·access_logs·sensor_logs·control_commands·salary_*·
--     power_billing·parking_spots 등 로그/거래성 테이블은 표시 이름
--     컬럼이 없어 표기 대상에서 제외한다(값 자체가 더미 수치).
--   - col NOT LIKE '%(더미)%' 가드로 중복 적용을 방지한다.
--   - V15 조명 장치(21~55)는 이미 "(더미)" 포함 → 가드에 의해 건너뜀.
-- ============================================================

-- 부서 (departments.dept_name) — UNIQUE 컬럼이나 각 행에 동일 접미사가
-- 붙으므로 기존 유일성은 유지된다.
UPDATE departments
   SET dept_name  = CONCAT(dept_name, ' (더미)'),
       updated_at = NOW()
 WHERE dept_name NOT LIKE '%(더미)%';

-- 사용자 (users.employee_name) — 로그인은 employee_number/email 기반이라
-- 표시 이름 변경은 인증에 영향 없음.
UPDATE users
   SET employee_name = CONCAT(employee_name, ' (더미)'),
       updated_at    = NOW()
 WHERE employee_name NOT LIKE '%(더미)%';

-- 구역 (zones.zone_name)
UPDATE zones
   SET zone_name  = CONCAT(zone_name, ' (더미)'),
       updated_at = NOW()
 WHERE zone_name NOT LIKE '%(더미)%';

-- 장비 (devices.device_name) — 1~20 기존 장비. 21~55(V15 조명)는 가드로 제외.
UPDATE devices
   SET device_name = CONCAT(device_name, ' (더미)'),
       updated_at  = NOW()
 WHERE device_name NOT LIKE '%(더미)%';

-- 자산 (assets.asset_name)
UPDATE assets
   SET asset_name = CONCAT(asset_name, ' (더미)'),
       updated_at = NOW()
 WHERE asset_name NOT LIKE '%(더미)%';

-- 예약 (reservations.reservations_title)
UPDATE reservations
   SET reservations_title = CONCAT(reservations_title, ' (더미)'),
       updated_at         = NOW()
 WHERE reservations_title NOT LIKE '%(더미)%';
