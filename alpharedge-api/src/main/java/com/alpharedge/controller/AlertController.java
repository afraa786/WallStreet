package com.alpharedge.controller;

import com.alpharedge.dto.request.CreateAlertRequest;
import com.alpharedge.dto.response.AlertDTO;
import com.alpharedge.service.AlertService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/v1/alerts")
@RequiredArgsConstructor
@Tag(name = "Alerts", description = "Email when a stock crosses a target price")
public class AlertController {

    private final AlertService alertService;

    @PostMapping
    @Operation(summary = "Create alert", description = "Checked every 5 minutes in market hours; switched off once it fires")
    public ResponseEntity<AlertDTO> create(@RequestHeader("X-User-Id") String userId,
                                           @Valid @RequestBody CreateAlertRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(alertService.createAlert(userId, request));
    }

    @GetMapping
    @Operation(summary = "Active alerts")
    public List<AlertDTO> list(@RequestHeader("X-User-Id") String userId) {
        return alertService.getUserAlerts(userId);
    }

    @DeleteMapping("/{id}")
    @Operation(summary = "Switch off alert")
    public ResponseEntity<Void> delete(@PathVariable String id, @RequestHeader("X-User-Id") String userId) {
        alertService.deactivateAlert(id, userId);
        return ResponseEntity.noContent().build();
    }
}
