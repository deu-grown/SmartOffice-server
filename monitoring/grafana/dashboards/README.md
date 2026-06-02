# Grafana 대시보드

이 디렉터리에 대시보드 JSON 을 두면 Grafana 가 자동 로드한다(provisioning/dashboards/dashboards.yml).

권장 공식 대시보드 (Grafana UI > Dashboards > Import > ID 입력):

- **19665** — k6 Prometheus (remote-write, native histogram 미사용 경로). VU/RPS/응답시간.
- **4701** 또는 **12900** — JVM (Micrometer). 힙/GC/스레드.
- **14430** — Spring Boot Statistics (http.server.requests 기반).
- **7362** — MySQL (mysqld-exporter).
- **763** — Redis (redis_exporter).
- **14282** — cAdvisor (컨테이너 리소스).

Import 시 데이터소스는 자동 등록된 `Prometheus` 를 선택한다.
JSON 파일을 직접 이 디렉터리에 커밋하면 import 없이 기동 시 자동 로드된다.
