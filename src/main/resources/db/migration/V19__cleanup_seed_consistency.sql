-- ═══════════════════════════════════════════════════════════════
-- SmartOffice — V19 시드 데이터 정합성 정리
-- 생성일: 2026-05-20
-- 목적:
--   2026-05 시드 정합성 점검에서 발견된 결함 보정.
--   원칙: 기존 V2~V17 절대 수정 금지 (Flyway 체크섬 보호) — 모든
--   보정은 본 V19 에서 UPDATE / INSERT 로 처리한다.
--   추가 가이드: V16 의 ' (더미)' 접미사가 표시 컬럼에 붙어 있으므로
--   문자열 비교는 LIKE / REPLACE 패턴을 사용한다.
--
-- 분류 가이드 (zone_type):
--   FLOOR = 층 단위 (예: 1층, 지하1층)
--   ROOM  = 벽으로 구획된 단일 실 (예: 회의실, 서버실)
--   AREA  = 좌석군·존 단위 (예: 개발팀 좌석, 카페 라운지)
--
-- 보정 항목 (HIGH 3 + MEDIUM 3 + LOW 4):
--   [HIGH-3]  V8:78   zones.zone_id=9 (지하2층) 부모 NULL 화
--   [HIGH-4]  V8:463-465 control_commands zone_id=14 × devices_id=6
--             3행을 zone_id=7 로 보정 (devices_id=6 의 실제 zone)
--   [HIGH-5]  V5:67   zones.zone_id=7 (서버실) zone_type ROOM 으로
--   [MED-6]   V5:40,34 / V8:70 users 이름·이메일 오타 정정
--             (문화왕→문무왕, 류관순→유관순, sejong.da→sejong.kim)
--   [MED-8]   V8:121  nfc_cards.card_id=7 LOST 처리 (재발급으로 12 신 카드)
--   [MED-9]   V5:57   nfc_cards.card_id=5 INACTIVE 처리 (퇴사자 카드)
--   [LOW-10]  V5:67   회의실 명명 톤 통일 (회의실A→회의실 A 등)
--   [LOW-11]  V8:63   users.user_id=11 dept_id 정정 (IoT팀→개발팀)
--   [LOW-12]  V5·V8   assets.category 'IT기기'→'IT 기기' 톤 통일
--   [LOW-13]  V8:17,40 users 비번 사번=비번 일치 (EMP007~012)
--             BCrypt 해시는 src/test/.../BcryptHashGeneratorTest 의
--             printV8EmployeeHashes() 로 사전 생성.
--
-- 추가 사항 (history) — SQL 처리 불요:
--   [HIGH-1]  V5:254-265 auth_result='ALLOW' 8건 → V9 에서 일괄 UPDATE 완료
--   [HIGH-2]  V5:209    parking_spots P-003='RESERVED' → V8 ⓪ UPDATE 완료
--   [LOW-14]  V7/V8 DATE_ADD 가독성 → 결함 아님
--   [LOW-15]  '사무기기'/'가전' 카테고리 → 이미 한글 톤 일관, 변경 불요
--   [LOW-16]  V8 access_logs (card_id=5, user_id=5) deny_reason → 의도된
--             로그성 시드라 보정 없음
--
-- 제외 (사용자 결정):
--   - V2:34 관리자 hired_at='2026-03-02' → 정상으로 결정, 변경 없음
-- ═══════════════════════════════════════════════════════════════


-- ───────────────────────────────────────────────────────────────
-- [HIGH-3] zones.zone_id=9 (지하2층) 의 부모 관계 해제
--   FLOOR 끼리의 self-ref 는 트리 뷰에서 어색 (지하1층 → 지하2층).
--   다른 FLOOR (zone_id 1·3·6·8) 와 동일하게 zone_parent_id=NULL 로 정정.
-- ───────────────────────────────────────────────────────────────
UPDATE zones
   SET zone_parent_id = NULL,
       updated_at     = NOW()
 WHERE zone_id = 9;


-- ───────────────────────────────────────────────────────────────
-- [HIGH-4] control_commands zone_id=14 × devices_id=6 3행 → zone_id=7
--   devices_id=6 (서버실 온도센서) 는 zone_id=7 (서버실) 소속.
--   V8 ⑭ 카페 라운지 시드에서 잘못된 디바이스 ID 매핑 → 시각화 시
--   (zone_id, devices_id) 조인 뷰가 어긋남.
--   주의: 본 보정 후 zone 14 (카페 라운지) 의 명령 시드는 0건이 됨.
--   대시보드 시연 시 zone 14 에 별도 LIGHT 명령을 보내려면 V15 의
--   조명 장치(devices_id 21~55) 를 사용해야 함.
-- ───────────────────────────────────────────────────────────────
UPDATE control_commands
   SET zone_id = 7
 WHERE zone_id = 14 AND devices_id = 6;


-- ───────────────────────────────────────────────────────────────
-- [HIGH-5] zones.zone_id=7 (서버실) zone_type AREA → ROOM
--   서버실은 벽으로 구획된 단일 실이므로 ROOM 이 맞음. V17 이 일부
--   회의실만 ROOM 으로 보정했으나 서버실은 누락됨.
--   zone_id=5 (개발팀 좌석) 은 좌석 군이라 AREA 그대로 유지.
-- ───────────────────────────────────────────────────────────────
UPDATE zones
   SET zone_type  = 'ROOM',
       updated_at = NOW()
 WHERE zone_id = 7;


-- ───────────────────────────────────────────────────────────────
-- [MED-6] 직원 이름·이메일 오타 정정
--   - user 5  '문화왕' → '문무왕' (실존 인물 X, 의도는 문무왕 추정)
--   - user 12 '류관순' → '유관순' (표준 표기)
--   - user 4  이메일 'sejong.da' → 'sejong.kim' (다른 행과 일관)
--   V16 ' (더미)' 접미사 보존을 위해 REPLACE 사용 (직접 SET 시
--   접미사 누락).
-- ───────────────────────────────────────────────────────────────
UPDATE users
   SET employee_name  = REPLACE(employee_name, '문화왕', '문무왕'),
       employee_email = 'moon.mw@grown.com',
       updated_at     = NOW()
 WHERE user_id = 5;

UPDATE users
   SET employee_name  = REPLACE(employee_name, '류관순', '유관순'),
       employee_email = 'yu.gs@grown.com',
       updated_at     = NOW()
 WHERE user_id = 12;

UPDATE users
   SET employee_email = 'sejong.kim@grown.com',
       updated_at     = NOW()
 WHERE user_id = 4;


-- ───────────────────────────────────────────────────────────────
-- [MED-8] nfc_cards.card_id=7 LOST 처리
--   V8 가 같은 user_id=7 에 ACTIVE 카드 2장(card_id 7, 12) 을 시드했다.
--   재발급 시나리오로 해석하여 구 카드(7) 를 LOST 로, 신 카드(12) 는
--   ACTIVE 유지.
-- ───────────────────────────────────────────────────────────────
UPDATE nfc_cards
   SET card_status = 'LOST',
       updated_at  = NOW()
 WHERE card_id = 7;


-- ───────────────────────────────────────────────────────────────
-- [MED-9] nfc_cards.card_id=5 INACTIVE 처리
--   user 5 (EMP005 문무왕) 는 INACTIVE (퇴사자) 인데 카드는 기본
--   ACTIVE. 출입 처리 흐름은 정상이나 카드 상태 표시가 어긋남.
-- ───────────────────────────────────────────────────────────────
UPDATE nfc_cards
   SET card_status = 'INACTIVE',
       updated_at  = NOW()
 WHERE card_id = 5;


-- ───────────────────────────────────────────────────────────────
-- [LOW-10] 회의실 명명 톤 통일
--   V8 회의실 C·D·E 는 영문 앞 공백 포함, V3·V5 회의실A·B 는 공백
--   없음. UI 정렬·검색 일관성을 위해 공백 포함으로 통일.
--   V16 ' (더미)' 접미사 보존을 위해 LIKE / REPLACE 패턴 사용.
--   비고: device_name 등 회의실 이름을 포함한 다른 표시 컬럼은
--   본 sprint 범위 밖 — SUGGESTIONS 에 후속 항목 등재.
-- ───────────────────────────────────────────────────────────────
UPDATE zones
   SET zone_name  = REPLACE(zone_name, '회의실A', '회의실 A'),
       updated_at = NOW()
 WHERE zone_name LIKE '회의실A%';

UPDATE zones
   SET zone_name  = REPLACE(zone_name, '회의실B', '회의실 B'),
       updated_at = NOW()
 WHERE zone_name LIKE '회의실B%';


-- ───────────────────────────────────────────────────────────────
-- [LOW-11] users.user_id=11 (안중근, 시니어 개발자) dept_id 정정
--   V8 가 dept_id=2 (IoT팀) 으로 시드했으나 "시니어 개발자" 라는
--   직책은 개발팀(dept_id=1) 이 일반적. 부서·직책 불일치 정리.
-- ───────────────────────────────────────────────────────────────
UPDATE users
   SET dept_id    = 1,
       updated_at = NOW()
 WHERE user_id = 11;


-- ───────────────────────────────────────────────────────────────
-- [LOW-12] assets.category 'IT기기' → 'IT 기기'
--   V5·V8 모두 'IT기기' (영문+한글 붙음). '사무기기'·'가전' 등
--   다른 카테고리가 한글 단어로 끊어 읽히는 톤이므로 영문/한글
--   사이에 공백을 넣어 통일.
-- ───────────────────────────────────────────────────────────────
UPDATE assets
   SET category   = 'IT 기기',
       updated_at = NOW()
 WHERE category = 'IT기기';


-- ───────────────────────────────────────────────────────────────
-- [LOW-13] users 비밀번호 사번=비번 일치 (EMP007 ~ EMP012)
--   V8 헤더 주석은 "사번=비번 정책" 명시하나 실 해시는 V5 의
--   EMP002~EMP006 해시를 재사용 → EMP007 의 실제 평문이 'EMP002'.
--   본 보정으로 EMP007~EMP012 각자의 평문이 사번과 일치하도록
--   해시를 재할당한다.
--   BCrypt 해시는 src/test/.../BcryptHashGeneratorTest.printV8EmployeeHashes
--   를 1회 실행해 사전 생성한 값 (salt 는 생성 시점에만 변동하며,
--   matches(평문, 해시) 는 어떤 salt 라도 성공).
-- ───────────────────────────────────────────────────────────────
UPDATE users SET password='$2a$10$uTNeoDJoKWTS/3hdgKumAu2Nuv415zD73WCEyjs/.H2udgqpr4zaS', updated_at=NOW() WHERE user_id=7;   -- EMP007
UPDATE users SET password='$2a$10$C8qwi1sxbI6saeXMTqO6EepSm7VjTs0xMrKFj2Drvta1TBzEeSuUO', updated_at=NOW() WHERE user_id=8;   -- EMP008
UPDATE users SET password='$2a$10$ZwVpwh155CN.IVi27MPVZ.O4POj2vCtfjK8yrKC5xSj/eEMEAm91u', updated_at=NOW() WHERE user_id=9;   -- EMP009
UPDATE users SET password='$2a$10$91TNMynSha7o0jfysGdkkuVrDTQXNU0g97zlqRoYAkYAqKeZr7jqC', updated_at=NOW() WHERE user_id=10;  -- EMP010
UPDATE users SET password='$2a$10$fCPj/RhmHB57LjCZUpPI7.8jMYJsQRgnZst.8lD20lC9z3Bchfdwa', updated_at=NOW() WHERE user_id=11;  -- EMP011
UPDATE users SET password='$2a$10$mQfNzqkec3m6C6JP.2/2mOF86tt8IC6tT/mH9nB6Kj15fQQ62BWCG', updated_at=NOW() WHERE user_id=12;  -- EMP012
