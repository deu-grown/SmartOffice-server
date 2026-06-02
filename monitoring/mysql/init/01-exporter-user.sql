-- mysqld-exporter 전용 모니터링 계정
-- 빈 데이터 볼륨 첫 기동에만 실행됨 (docker-entrypoint-initdb.d).
-- exporter 는 별도 컨테이너 IP 에서 접속하므로 반드시 @'%' 로 생성한다 (@'localhost' 면 Access denied).
-- .my.cnf 의 user/password 와 반드시 일치시킬 것.
CREATE USER IF NOT EXISTS 'exporter'@'%' IDENTIFIED BY 'exporterpw';
GRANT PROCESS, REPLICATION CLIENT, SELECT ON *.* TO 'exporter'@'%';
FLUSH PRIVILEGES;
