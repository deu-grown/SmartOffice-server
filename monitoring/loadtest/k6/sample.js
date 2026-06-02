// k6 부하테스트 샘플 시나리오
//
// 실행 (Prometheus remote-write 로 결과 push → Grafana 19665 대시보드):
//   K6_PROMETHEUS_RW_SERVER_URL=http://localhost:9090/api/v1/write \
//   K6_PROMETHEUS_RW_TREND_STATS="p(95),p(99),avg,min,max,sum" \
//   k6 run --out experimental-prometheus-rw monitoring/loadtest/k6/sample.js
//
// TREND_STATS 를 지정하지 않으면 19665 대시보드의 p95 패널이 빈다(기본 trend stats 빈약).
//
// 토큰 확보 경로 (env AUTH_MODE 로 전환, 기본 login):
//   - login     : POST /api/v1/auth/login (시드 계정 admin@grown.com / EMP001) — 실제 인증 경로 부하
//   - test-login: POST /api/v1/auth/test-login (!prod 전용, BCrypt 생략, 토큰만 빠르게)
import http from "k6/http";
import { check, sleep } from "k6";
import { Trend } from "k6/metrics";

const BASE_URL = __ENV.BASE_URL || "http://localhost:8080";
const AUTH_MODE = __ENV.AUTH_MODE || "login";

const meLatency = new Trend("me_latency", true);

export const options = {
  stages: [
    { duration: "30s", target: 20 }, // ramp-up
    { duration: "1m", target: 20 },  // sustain
    { duration: "30s", target: 0 },  // ramp-down
  ],
  thresholds: {
    http_req_failed: ["rate<0.01"],
    http_req_duration: ["p(95)<500"], // 비기능 요구사항: 95% 500ms 이내
  },
};

// setup: 토큰 1회 확보 후 default 로 전달
export function setup() {
  let res;
  if (AUTH_MODE === "test-login") {
    res = http.post(
      `${BASE_URL}/api/v1/auth/test-login`,
      JSON.stringify({ email: "lt-user@smartoffice.local", role: "USER" }),
      { headers: { "Content-Type": "application/json" } }
    );
  } else {
    res = http.post(
      `${BASE_URL}/api/v1/auth/login`,
      JSON.stringify({ email: "admin@grown.com", password: "EMP001" }),
      { headers: { "Content-Type": "application/json" } }
    );
  }

  check(res, { "auth 200": (r) => r.status === 200 });
  // 공통 응답 래퍼: ApiResponse<T> { code, message, data }
  const token = res.json("data.accessToken");
  if (!token) {
    throw new Error(`토큰 확보 실패 (status=${res.status}, body=${res.body})`);
  }
  return { token };
}

// 메인 시나리오: 확보한 토큰으로 보호된 조회 엔드포인트 호출 (DB/Redis 부하)
export default function (data) {
  const params = {
    headers: { Authorization: `Bearer ${data.token}` },
  };

  const res = http.get(`${BASE_URL}/api/v1/auth/me`, params);
  meLatency.add(res.timings.duration);
  check(res, {
    "me 200": (r) => r.status === 200,
  });

  sleep(1);
}
