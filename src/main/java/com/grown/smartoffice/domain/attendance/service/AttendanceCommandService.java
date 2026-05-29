package com.grown.smartoffice.domain.attendance.service;

import com.grown.smartoffice.domain.attendance.entity.Attendance;
import com.grown.smartoffice.domain.attendance.entity.AttendanceStatus;
import com.grown.smartoffice.domain.attendance.repository.AttendanceRepository;
import com.grown.smartoffice.domain.user.entity.User;
import com.grown.smartoffice.domain.user.repository.UserRepository;
import com.grown.smartoffice.global.exception.CustomException;
import com.grown.smartoffice.global.exception.ErrorCode;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.Optional;

@Service
@RequiredArgsConstructor
public class AttendanceCommandService {

    private final AttendanceRepository attendanceRepository;
    private final UserRepository userRepository;

    @Transactional
    public void recordTag(Long userId, LocalDateTime taggedAt, String direction) {
        LocalDate workDate = taggedAt.toLocalDate();
        boolean isOut = "OUT".equalsIgnoreCase(direction);

        Optional<Attendance> existing = attendanceRepository.findByUser_UserIdAndWorkDate(userId, workDate);

        // 레코드가 이미 있으면(정상 출근 또는 배치가 만든 ABSENT placeholder 포함) 방향에 맞게 갱신한다.
        if (existing.isPresent()) {
            Attendance attendance = existing.get();
            if (isOut) {
                attendance.recordCheckOut(taggedAt);
            } else {
                attendance.recordCheckIn(taggedAt);
            }
            return;
        }

        // 레코드 없음 → 신규 생성. OUT 이 먼저 들어오는 드문 케이스는 checkOut 만 채운다.
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new CustomException(ErrorCode.USER_NOT_FOUND));
        Attendance attendance = Attendance.builder()
                .user(user)
                .workDate(workDate)
                .checkIn(isOut ? null : taggedAt)
                .attendanceStatus(AttendanceStatus.NORMAL)
                .build();
        if (isOut) {
            attendance.recordCheckOut(taggedAt);
        }
        attendanceRepository.save(attendance);
    }

    @Transactional
    public void correctAttendance(Long attendanceId, LocalDateTime checkIn, LocalDateTime checkOut, String note) {
        Attendance attendance = attendanceRepository.findById(attendanceId)
                .orElseThrow(() -> new CustomException(ErrorCode.ATTENDANCE_NOT_FOUND));
        attendance.correct(checkIn, checkOut, note);
    }
}
