package com.grown.smartoffice.domain.device.dto;

import com.grown.smartoffice.domain.device.entity.Device;
import lombok.Getter;

/**
 * 조명 장치 목록 응답 (USER+ 앱 조명 제어 화면용).
 * mqttTopic·serialNumber 등 운영 정보는 제외하고 제어에 필요한 최소 필드만 노출한다.
 */
@Getter
public class LightDeviceResponse {

    private final Long deviceId;
    private final String deviceName;
    private final Long zoneId;
    private final String zoneName;

    public LightDeviceResponse(Device device) {
        this.deviceId = device.getDevicesId();
        this.deviceName = device.getDeviceName();
        this.zoneId = device.getZone().getZoneId();
        this.zoneName = device.getZone().getZoneName();
    }
}
