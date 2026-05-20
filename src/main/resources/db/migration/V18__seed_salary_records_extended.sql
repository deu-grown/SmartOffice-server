-- ═══════════════════════════════════════════════════════════════
-- SmartOffice — V18 급여 데이터 보강 (시연용)
-- 생성일: 2026-05-20
-- 목적:
--   USER `/api/v1/salary/records/me` 가 `salrec_status='CONFIRMED'`
--   조건으로만 본인 급여를 반환하는데, V5·V8 시점 시드만으로는
--   ACTIVE USER 9명(user_id 2·3·4·6·7·8·9·10·11) 중 일부만 기록을
--   보유하거나 모두 DRAFT 상태라 모바일 앱에서 404 가 떨어진다.
--   본 마이그레이션은 ACTIVE USER 9명 모두에게 2026-03·04·05 3개월치
--   CONFIRMED 급여 내역이 1행씩 존재하도록 보강한다.
--
-- 구성:
--   (a) salary_settings 보강 — salset_id=9 '채용담당' (V5·V8 누락)
--   (b) monthly_attendance 신규 19행
--       - user 2·3·4·6 × 2026-03            (4행, V5·V8 미커버)
--       - user 7·8·9·10·11 × 2026-03·04·05  (15행, V5·V8 미커버)
--   (c) salary_records 신규 19행 (모두 CONFIRMED, (user_id,year,month)
--       UNIQUE 충돌 없도록 V5·V8와 겹치지 않는 조합만 사용)
--   (d) user 3 의 4·5월 DRAFT → CONFIRMED 보정 (2행 UPDATE)
--
-- 가드:
--   - INSERT IGNORE + UNIQUE (user_id,year,month) 로 재실행 안전.
--   - monat_id 는 서브쿼리로 해결하여 신규/기존 monthly_attendance
--     양쪽 모두 매칭 (V5·V8 패턴 동일).
--   - user 3 UPDATE 의 base/overtime/total SET 은 기존 값과 동일해
--     사실상 no-op 이지만, 향후 직책이 변경된 환경에서 마이그레이션
--     이 재적용되더라도 잘못된 금액이 박히는 사고를 명시적으로 차단.
--
-- 비고:
--   - user 5·12 는 users.status='INACTIVE' 라 정책상 급여 미생성.
--     V19 에서 이름·이메일은 정정하되 salary 는 채우지 않는다.
--   - overtime_pay 수치는 V8 패턴(분당 약 6,250원)을 그대로 따른다.
-- ═══════════════════════════════════════════════════════════════


-- ───────────────────────────────────────────────────────────────
-- (a) 급여 기준 — salset_id=9 '채용담당' (EMP010 강감찬 매핑용)
-- ───────────────────────────────────────────────────────────────
INSERT IGNORE INTO salary_settings (salset_id, salset_position, base_salary, overtime_rate, night_rate,
                                    effective_from, effective_to, created_at, updated_at)
VALUES
    (9, '채용담당', 3700000, 1.5, 2.0, '2026-01-01', NULL, NOW(), NOW());


-- ───────────────────────────────────────────────────────────────
-- (b) 월간 근태 — 19행
--   분포는 V5·V8 패턴(2,100~2,200분 / overtime 0~120 / LATE·ABSENT·
--   EARLY_LEAVE 가벼운 혼합)을 따른다. 일별 attendance 행은 본 sprint
--   범위 밖이며 시연/대시보드 노출은 monthly_attendance 만으로 충분.
-- ───────────────────────────────────────────────────────────────
INSERT IGNORE INTO monthly_attendance (user_id, monat_year, monat_month,
                                       monat_total_work_minutes, monat_overtime_minutes,
                                       late_count, early_leave_count, absent_count,
                                       created_at, updated_at)
VALUES
    -- 2026-03 — user 2·3·4·6 (V5·V8 미커버)
    (2,  2026, 3, 2200,  60, 0, 0, 0, NOW(), NOW()),
    (3,  2026, 3, 2150,   0, 1, 0, 0, NOW(), NOW()),
    (4,  2026, 3, 2180,  30, 0, 0, 0, NOW(), NOW()),
    (6,  2026, 3, 2160,   0, 0, 0, 0, NOW(), NOW()),

    -- user 7 (디자이너)
    (7,  2026, 3, 2200,  90, 0, 0, 0, NOW(), NOW()),
    (7,  2026, 4, 2180,  60, 0, 0, 0, NOW(), NOW()),
    (7,  2026, 5, 2170,   0, 1, 0, 0, NOW(), NOW()),

    -- user 8 (디자이너)
    (8,  2026, 3, 2100,   0, 0, 0, 1, NOW(), NOW()),
    (8,  2026, 4, 2200,  30, 0, 0, 0, NOW(), NOW()),
    (8,  2026, 5, 2190,   0, 0, 0, 0, NOW(), NOW()),

    -- user 9 (인사담당)
    (9,  2026, 3, 2160,   0, 0, 0, 0, NOW(), NOW()),
    (9,  2026, 4, 2150,   0, 0, 1, 0, NOW(), NOW()),
    (9,  2026, 5, 2170,   0, 0, 0, 0, NOW(), NOW()),

    -- user 10 (채용담당)
    (10, 2026, 3, 2120,   0, 0, 0, 1, NOW(), NOW()),
    (10, 2026, 4, 2160,   0, 1, 0, 0, NOW(), NOW()),
    (10, 2026, 5, 2160,   0, 0, 0, 0, NOW(), NOW()),

    -- user 11 (시니어 개발자)
    (11, 2026, 3, 2200, 120, 0, 0, 0, NOW(), NOW()),
    (11, 2026, 4, 2190,  90, 0, 0, 0, NOW(), NOW()),
    (11, 2026, 5, 2180,  60, 0, 0, 0, NOW(), NOW());


-- ───────────────────────────────────────────────────────────────
-- (c) 급여 기록 — 19행, 모두 CONFIRMED
--   직책 매핑 (salary_settings):
--     user 2·3        → salset 2 개발자        base 4,000,000
--     user 4          → salset 3 펌웨어        base 4,200,000
--     user 6          → salset 5 회계담당      base 3,600,000
--     user 7·8        → salset 6 디자이너      base 3,900,000
--     user 9          → salset 7 인사담당      base 3,700,000
--     user 10         → salset 9 채용담당      base 3,700,000  (V18 신규)
--     user 11         → salset 8 시니어 개발자 base 5,500,000
--   overtime_pay 패턴: V8 따라 분당 약 6,250원
--     60분 → 375,000   90분 → 562,500   120분 → 750,000
-- ───────────────────────────────────────────────────────────────
INSERT IGNORE INTO salary_records (user_id, monat_id, salset_id,
                                   salrec_year, salrec_month,
                                   salrec_base_salary, overtime_pay, total_pay, salrec_status,
                                   created_at, updated_at)
VALUES
    -- 2026-03 — user 2·3·4·6 (V5·V8 미커버, CONFIRMED 로 시연)
    (2,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 2  AND monat_year = 2026 AND monat_month = 3),
     2, 2026, 3, 4000000, 375000, 4375000, 'CONFIRMED', NOW(), NOW()),
    (3,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 3  AND monat_year = 2026 AND monat_month = 3),
     2, 2026, 3, 4000000,      0, 4000000, 'CONFIRMED', NOW(), NOW()),
    (4,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 4  AND monat_year = 2026 AND monat_month = 3),
     3, 2026, 3, 4200000, 187500, 4387500, 'CONFIRMED', NOW(), NOW()),
    (6,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 6  AND monat_year = 2026 AND monat_month = 3),
     5, 2026, 3, 3600000,      0, 3600000, 'CONFIRMED', NOW(), NOW()),

    -- user 7 디자이너 (3·4·5월)
    (7,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 7  AND monat_year = 2026 AND monat_month = 3),
     6, 2026, 3, 3900000, 562500, 4462500, 'CONFIRMED', NOW(), NOW()),
    (7,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 7  AND monat_year = 2026 AND monat_month = 4),
     6, 2026, 4, 3900000, 375000, 4275000, 'CONFIRMED', NOW(), NOW()),
    (7,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 7  AND monat_year = 2026 AND monat_month = 5),
     6, 2026, 5, 3900000,      0, 3900000, 'CONFIRMED', NOW(), NOW()),

    -- user 8 디자이너 (3·4·5월)
    (8,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 8  AND monat_year = 2026 AND monat_month = 3),
     6, 2026, 3, 3900000,      0, 3900000, 'CONFIRMED', NOW(), NOW()),
    (8,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 8  AND monat_year = 2026 AND monat_month = 4),
     6, 2026, 4, 3900000, 187500, 4087500, 'CONFIRMED', NOW(), NOW()),
    (8,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 8  AND monat_year = 2026 AND monat_month = 5),
     6, 2026, 5, 3900000,      0, 3900000, 'CONFIRMED', NOW(), NOW()),

    -- user 9 인사담당 (3·4·5월)
    (9,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 9  AND monat_year = 2026 AND monat_month = 3),
     7, 2026, 3, 3700000,      0, 3700000, 'CONFIRMED', NOW(), NOW()),
    (9,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 9  AND monat_year = 2026 AND monat_month = 4),
     7, 2026, 4, 3700000,      0, 3700000, 'CONFIRMED', NOW(), NOW()),
    (9,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 9  AND monat_year = 2026 AND monat_month = 5),
     7, 2026, 5, 3700000,      0, 3700000, 'CONFIRMED', NOW(), NOW()),

    -- user 10 채용담당 (3·4·5월, salset 9 신규 직책 사용)
    (10,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 10 AND monat_year = 2026 AND monat_month = 3),
     9, 2026, 3, 3700000,      0, 3700000, 'CONFIRMED', NOW(), NOW()),
    (10,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 10 AND monat_year = 2026 AND monat_month = 4),
     9, 2026, 4, 3700000,      0, 3700000, 'CONFIRMED', NOW(), NOW()),
    (10,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 10 AND monat_year = 2026 AND monat_month = 5),
     9, 2026, 5, 3700000,      0, 3700000, 'CONFIRMED', NOW(), NOW()),

    -- user 11 시니어 개발자 (3·4·5월)
    (11,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 11 AND monat_year = 2026 AND monat_month = 3),
     8, 2026, 3, 5500000, 750000, 6250000, 'CONFIRMED', NOW(), NOW()),
    (11,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 11 AND monat_year = 2026 AND monat_month = 4),
     8, 2026, 4, 5500000, 562500, 6062500, 'CONFIRMED', NOW(), NOW()),
    (11,
     (SELECT monat_id FROM monthly_attendance WHERE user_id = 11 AND monat_year = 2026 AND monat_month = 5),
     8, 2026, 5, 5500000, 375000, 5875000, 'CONFIRMED', NOW(), NOW());


-- ───────────────────────────────────────────────────────────────
-- (d) user 3 의 2026-04·05 DRAFT → CONFIRMED 보정
--   USER `/me` 가 CONFIRMED 만 조회하므로 user 3 은 두 달 모두 404.
--   user 3 직책은 V5 이후 '개발자' 그대로 → salset_id=2 매핑 불변.
--   기존 DRAFT 행의 금액(4,000,000) 은 salset.base_salary 와 일치하므로
--   재계산은 사실 불요. 단 향후 직책 변경 환경에서의 사고 방지를 위해
--   금액 컬럼도 함께 명시적으로 SET 한다.
-- ───────────────────────────────────────────────────────────────
UPDATE salary_records
   SET salrec_status='CONFIRMED',
       salrec_base_salary=4000000,
       overtime_pay=0,
       total_pay=4000000,
       updated_at=NOW()
 WHERE user_id=3
   AND salrec_year=2026
   AND salrec_month IN (4, 5)
   AND salrec_status='DRAFT';
