-- ============================================================
-- SmartOffice — V17 zones.reservable 컬럼 도입 & 회의실 분류 일관화
-- 생성일: 2026-05-20
-- 목적:
--   1) zones 테이블에 예약 가능 여부 (reservable) 컬럼을 추가하여
--      "공간 분류(zone_type)" 와 "예약 대상 여부" 라는 두 축을 분리한다.
--      향후 휴게실·라운지 등이 예약 대상에 포함되어도 enum 변경 없이
--      reservable 토글만으로 노출 범위를 조정할 수 있다.
--   2) 회의실 A(zone_id=2) / B(zone_id=4) 가 과거 시드(V3·V5)에서 AREA
--      타입으로 들어가 V8 의 회의실 C·D·E (ROOM) 와 분류가 어긋난 상태였다.
--      모든 회의실을 ROOM 으로 통일한다.
--   3) 회의실 5종 (A·B·C·D·E = zone_id 2,4,10,11,12) 만 reservable=TRUE
--      로 설정. 휴게실·라운지·서버실·층·주차장 등은 기본값 FALSE 유지.
-- 비고:
--   - 새 zone 등록 시 기본값은 FALSE — 관리자가 명시적으로 TRUE 로 토글.
--   - V7 시드 예약(zone 2·4 참조) 은 reservable=TRUE 가 되어 정합성 유지.
-- ============================================================

ALTER TABLE zones
    ADD COLUMN reservable BOOLEAN NOT NULL DEFAULT FALSE;

UPDATE zones SET zone_type = 'ROOM' WHERE zone_id IN (2, 4);

UPDATE zones SET reservable = TRUE WHERE zone_id IN (2, 4, 10, 11, 12);
