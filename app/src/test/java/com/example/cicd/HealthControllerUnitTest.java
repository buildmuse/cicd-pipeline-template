package com.example.cicd;

import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

class HealthControllerUnitTest {

    @Test
    void health_returns_ok() {
        var result = new HealthController().health();
        assertThat(result).containsEntry("status", "ok");
    }
}
