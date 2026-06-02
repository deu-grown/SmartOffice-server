# 부하테스트 모니터링 스택 (로컬 학습용)

SmartOffice 백엔드에 k6 / JMeter 로 부하를 걸고, **받는 쪽(서버/인프라) + 거는 쪽(부하도구)** 지표를
하나의 Grafana 타임라인에서 관측하기 위한 Prometheus + Grafana 풀스택이다.

- 스택: Spring(actuator/prometheus) + Prometheus + Grafana + cAdvisor + mysqld-exporter + redis-exporter
- 환경: 로컬 Docker (Windows / Docker Desktop / WSL2)
- 기존 dev 스택(`docker-compose.yml`)과 독립: 별도 프로젝트명 `smartoffice-lt`, DB/Redis 호스트 포트 미노출

## 구성 요소

| URL | 용도 |
|-----|------|
| http://localhost:8080/actuator/prometheus | Spring 메트릭(JVM/HTTP/HikariCP/Tomcat) |
| http://localhost:9090 | Prometheus (Targets/쿼리) |
| http://localhost:3000 | Grafana (admin/admin) |

## 기동 순서

```bash
# 1) jar 빌드 (Dockerfile 이 build/libs/*.jar 복사. clean 으로 잔여 jar 충돌 방지)
./gradlew clean bootJar

# 2) 풀스택 기동 (레포 루트에서 실행)
docker compose -p smartoffice-lt -f monitoring/docker-compose.loadtest.yml up -d --build

# 3) app 이 healthy 가 될 때까지 대기 (= Flyway V1~V19 적용 + 시드 완료 시점)
docker compose -p smartoffice-lt -f monitoring/docker-compose.loadtest.yml ps

# 4) 시드 인증 sanity (빈 DB 에 시드가 들어갔는지 확인)
curl -s -X POST http://localhost:8080/api/v1/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"admin@grown.com","password":"EMP001"}'
#   → data.accessToken 이 반환되면 OK
```

> **빈 DB 자동 부트스트랩**: loadtest mysql 은 새 빈 볼륨이지만, app 부팅 시 Flyway 가 스키마(V1) +
> 시드(V2 admin@grown.com / EMP001, V5·V8 USER 등)를 전부 생성한다. 별도 schema/seed 작업 불필요.

## Grafana 대시보드

UI > Dashboards > Import 로 가져온다(데이터소스는 자동 등록된 `Prometheus` 선택). 권장 ID 는
`grafana/dashboards/README.md` 참조 (k6 19665, JVM 4701/12900, MySQL 7362, Redis 763, cAdvisor 14282 등).

## k6 실행

```bash
K6_PROMETHEUS_RW_SERVER_URL=http://localhost:9090/api/v1/write \
K6_PROMETHEUS_RW_TREND_STATS="p(95),p(99),avg,min,max,sum" \
k6 run --out experimental-prometheus-rw monitoring/loadtest/k6/sample.js

# 토큰 경로 전환: 기본 login(실제 인증 부하) / test-login(BCrypt 생략, 토큰만 빠르게)
#   AUTH_MODE=test-login k6 run ... sample.js
```

- **`K6_PROMETHEUS_RW_TREND_STATS` 를 빼면 19665 대시보드의 p95 패널이 빈다**(기본 trend stats 빈약).
- native histogram 경로(`--enable-feature=native-histograms` + 대시보드 18030)와 **섞지 말 것** — 본 구성은 19665 경로.
- k6 결과 + 서버측(JVM/cAdvisor/MySQL) 지표를 같은 시간축에서 겹쳐 보면 병목(앱/DB/CPU)을 진단할 수 있다.

## JMeter 실행 (보조)

1차는 자체 HTML 대시보드 리포트로 보고, 서버측은 Grafana 와 시간대 대조한다.

```bash
jmeter -n -t plan.jmx -l result.jtl -e -o report/
```

Prometheus 직결이 필요하면 `jmeter-prometheus-plugin`(Backend Listener) 도입은 후속 과제.

## 정리

```bash
docker compose -p smartoffice-lt -f monitoring/docker-compose.loadtest.yml down -v
```

- `-v` 는 Prometheus 데이터 + loadtest DB 볼륨을 삭제한다(다음 기동 시 Flyway 가 빈 DB 를 다시 채움).
- **결과를 보존하려면**: compose 의 prometheus 에 named volume(`/prometheus`)을 추가하고 `down`(`-v` 없이) 사용.

## 트러블슈팅

- **호스트 8080 경합**: IDE 등에서 앱을 8080 으로 띄워둔 채 컨테이너를 올리면 충돌. **부하 전에 로컬 실행 앱을 먼저 종료**.
- **mysqld-exporter 가 바로 죽음**: 컨테이너 로그(`docker logs smartoffice-lt-mysqld-exporter`)에서
  - `no user specified in section` → `.my.cnf` 의 user/password 누락 확인.
  - `Access denied` → 계정이 `@'%'` 인지, `.my.cnf` 와 `01-exporter-user.sql` 의 자격증명이 일치하는지 확인.
  - host 가 무시되면 폴백: command 를 `--mysqld.address=mysql:3306 --mysqld.username=exporter` 로 바꾸고 `MYSQLD_EXPORTER_PASSWORD` env 주입.
  - init 스크립트는 **빈 데이터 볼륨 첫 기동에만** 실행된다. 계정 변경 후엔 `down -v` 로 볼륨을 비우고 재기동.
- **cAdvisor 메모리 메트릭이 0 (WSL2)**: Docker Desktop/WSL2 에선 일부 메모리 메트릭이 0 으로 나올 수 있다.
  JVM 힙/GC 는 micrometer 지표(JVM 대시보드)가 더 정확하므로, cAdvisor 는 컨테이너 단위 **CPU/네트워크** 위주로 본다.
