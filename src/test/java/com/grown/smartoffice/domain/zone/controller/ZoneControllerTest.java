package com.grown.smartoffice.domain.zone.controller;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.grown.smartoffice.domain.zone.dto.*;
import com.grown.smartoffice.domain.zone.entity.ZoneType;
import com.grown.smartoffice.domain.zone.service.ZoneService;
import com.grown.smartoffice.global.exception.CustomException;
import com.grown.smartoffice.global.exception.ErrorCode;
import com.grown.smartoffice.support.TestSecurityConfig;
import com.grown.smartoffice.support.WithMockAdminUser;
import com.grown.smartoffice.support.WithMockEmployeeUser;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;
import java.util.Map;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(ZoneController.class)
@Import(TestSecurityConfig.class)
class ZoneControllerTest {

    @Autowired MockMvc mockMvc;
    final ObjectMapper objectMapper = new ObjectMapper();

    @MockitoBean ZoneService zoneService;

    // ── 인증·권한 ──────────────────────────────────────────

    @Test
    @DisplayName("GET /zones — 인증 없음 → 401")
    void list_noAuth_401() throws Exception {
        mockMvc.perform(get("/api/v1/zones"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("GET /zones — EMPLOYEE 권한 → 403")
    @WithMockEmployeeUser
    void list_asEmployee_403() throws Exception {
        mockMvc.perform(get("/api/v1/zones"))
                .andExpect(status().isForbidden());
    }

    // ── 목록 조회 ──────────────────────────────────────────

    // ── 예약 가능 구역 조회 (일반 사용자 접근 가능) ──────────────

    @Test
    @DisplayName("GET /zones/reservable — 인증 없음 → 401")
    void reservable_noAuth_401() throws Exception {
        mockMvc.perform(get("/api/v1/zones/reservable"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("GET /zones/reservable — EMPLOYEE → 200 (class-level ADMIN 오버라이드)")
    @WithMockEmployeeUser
    void reservable_asEmployee_200() throws Exception {
        given(zoneService.getReservableZones()).willReturn(List.of(
                ZoneListItemResponse.builder().id(2L).name("회의실A").zoneType(ZoneType.ROOM).reservable(true).build(),
                ZoneListItemResponse.builder().id(10L).name("회의실C").zoneType(ZoneType.ROOM).reservable(true).build()));

        mockMvc.perform(get("/api/v1/zones/reservable"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].name").value("회의실A"))
                .andExpect(jsonPath("$.data[0].reservable").value(true))
                .andExpect(jsonPath("$.data[1].reservable").value(true));
    }

    @Test
    @DisplayName("GET /zones/reservable — ADMIN → 200")
    @WithMockAdminUser
    void reservable_asAdmin_200() throws Exception {
        given(zoneService.getReservableZones()).willReturn(List.of());

        mockMvc.perform(get("/api/v1/zones/reservable"))
                .andExpect(status().isOk());
    }

    @Test
    @DisplayName("GET /zones — ADMIN → 200, 목록 반환")
    @WithMockAdminUser
    void list_asAdmin_200() throws Exception {
        given(zoneService.getZones(null, null)).willReturn(List.of(
                ZoneListItemResponse.builder().id(1L).name("1층").zoneType(ZoneType.FLOOR).build()));

        mockMvc.perform(get("/api/v1/zones"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].name").value("1층"));
    }

    // ── 트리 조회 ──────────────────────────────────────────

    @Test
    @DisplayName("GET /zones/tree — ADMIN → 200, children 포함")
    @WithMockAdminUser
    void tree_asAdmin_200() throws Exception {
        ZoneTreeResponse child = ZoneTreeResponse.builder()
                .id(2L).name("회의실A").zoneType(ZoneType.AREA).children(List.of()).build();
        ZoneTreeResponse root = ZoneTreeResponse.builder()
                .id(1L).name("1층").zoneType(ZoneType.FLOOR).children(List.of(child)).build();
        given(zoneService.getZoneTree()).willReturn(List.of(root));

        mockMvc.perform(get("/api/v1/zones/tree"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].children[0].name").value("회의실A"));
    }

    // ── 등록 ──────────────────────────────────────────────

    @Test
    @DisplayName("POST /zones — ADMIN → 201")
    @WithMockAdminUser
    void create_asAdmin_201() throws Exception {
        given(zoneService.createZone(any())).willReturn(
                ZoneCreateResponse.builder().id(1L).name("1층").zoneType(ZoneType.FLOOR).build());

        String body = objectMapper.writeValueAsString(Map.of("name", "1층", "zoneType", "FLOOR"));

        mockMvc.perform(post("/api/v1/zones")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.id").value(1));
    }

    @Test
    @DisplayName("POST /zones — @NotBlank name 누락 → 400")
    @WithMockAdminUser
    void create_missingName_400() throws Exception {
        String body = objectMapper.writeValueAsString(Map.of("zoneType", "FLOOR"));

        mockMvc.perform(post("/api/v1/zones")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isBadRequest());
    }

    // ── 삭제 ──────────────────────────────────────────────

    @Test
    @DisplayName("DELETE /zones/{id} — ADMIN → 200")
    @WithMockAdminUser
    void delete_asAdmin_200() throws Exception {
        mockMvc.perform(delete("/api/v1/zones/1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.code").value("success"));

        verify(zoneService).deleteZone(1L);
    }

    @Test
    @DisplayName("DELETE /zones/{id} — 하위 구역 존재 시 409")
    @WithMockAdminUser
    void delete_hasChildren_409() throws Exception {
        doThrow(new CustomException(ErrorCode.ZONE_HAS_CHILDREN))
                .when(zoneService).deleteZone(1L);

        mockMvc.perform(delete("/api/v1/zones/1"))
                .andExpect(status().isConflict());
    }

    // ── 수정 — body deserialize + partial update 회귀 방지 ──────

    @Test
    @DisplayName("PUT /zones/{id} — name 만 → 200")
    @WithMockAdminUser
    void update_nameOnly_200() throws Exception {
        given(zoneService.updateZone(eq(1L), any())).willReturn(
                ZoneUpdateResponse.builder().id(1L).name("새이름").zoneType(ZoneType.AREA).build());

        String body = objectMapper.writeValueAsString(Map.of("name", "새이름"));

        mockMvc.perform(put("/api/v1/zones/1")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.code").value("success"));

        verify(zoneService).updateZone(eq(1L), any());
    }

    @Test
    @DisplayName("PUT /zones/{id} — parentId 만 → 200")
    @WithMockAdminUser
    void update_parentIdOnly_200() throws Exception {
        given(zoneService.updateZone(eq(2L), any())).willReturn(
                ZoneUpdateResponse.builder().id(2L).name("회의실A").zoneType(ZoneType.AREA).parentId(1L).build());

        String body = objectMapper.writeValueAsString(Map.of("parentId", 1));

        mockMvc.perform(put("/api/v1/zones/2")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.parentId").value(1));
    }

    @Test
    @DisplayName("PUT /zones/{id} — clearParent=true → 200 (deserialize 회귀 방지 핵심)")
    @WithMockAdminUser
    void update_clearParentTrue_200() throws Exception {
        given(zoneService.updateZone(eq(3L), any())).willReturn(
                ZoneUpdateResponse.builder().id(3L).name("창고").zoneType(ZoneType.AREA).build());

        String body = objectMapper.writeValueAsString(Map.of("clearParent", true));

        mockMvc.perform(put("/api/v1/zones/3")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.code").value("success"));
    }

    @Test
    @DisplayName("PUT /zones/{id} — 전체 필드 (parentId=null + clearParent=true) → 200")
    @WithMockAdminUser
    void update_allFields_200() throws Exception {
        given(zoneService.updateZone(eq(4L), any())).willReturn(
                ZoneUpdateResponse.builder().id(4L).name("x").zoneType(ZoneType.ROOM).description("y").build());

        String body = "{\"name\":\"x\",\"zoneType\":\"ROOM\",\"parentId\":null,\"clearParent\":true,\"description\":\"y\"}";

        mockMvc.perform(put("/api/v1/zones/4")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.zoneType").value("ROOM"))
                .andExpect(jsonPath("$.data.description").value("y"));
    }

    @Test
    @DisplayName("PUT /zones/{id} — 빈 body {} → 200 (partial update 회귀 방지)")
    @WithMockAdminUser
    void update_emptyBody_200() throws Exception {
        given(zoneService.updateZone(eq(5L), any())).willReturn(
                ZoneUpdateResponse.builder().id(5L).name("기존").zoneType(ZoneType.FLOOR).build());

        mockMvc.perform(put("/api/v1/zones/5")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.code").value("success"));
    }
}
