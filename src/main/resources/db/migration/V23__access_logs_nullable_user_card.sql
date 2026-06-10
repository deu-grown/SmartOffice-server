-- 미등록 카드(등록 안 된 UID) 태그도 access_logs 에 DENIED 로 기록하기 위해
-- user_id / card_id 를 NULL 허용으로 완화한다.
-- (등록 카드 거부 - 분실/만료/비활성/퇴사 - 는 기존대로 user/card 를 채워 저장. 미등록만 NULL.)
-- FK 제약(FK_USERS_TO_ACCESS_LOGS, FK_NFC_CARDS_TO_ACCESS_LOGS)은 NULL 값을 검사하지 않으므로
-- 컬럼 NULL 허용만으로 충분하다(제약 재생성 불필요).
ALTER TABLE `access_logs` MODIFY `user_id` BIGINT NULL;
ALTER TABLE `access_logs` MODIFY `card_id` BIGINT NULL;
