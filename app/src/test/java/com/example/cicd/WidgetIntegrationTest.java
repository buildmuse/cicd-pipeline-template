package com.example.cicd;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Component 3: integration test against real Postgres via Testcontainers.
 * H2 lies — Flyway, JSONB, partial indexes, sequence semantics all diverge.
 * Green on H2 still dies in prod.
 */
@SpringBootTest
@Testcontainers
class WidgetIntegrationTest {

    @Container
    @ServiceConnection
    static PostgreSQLContainer<?> postgres = new PostgreSQLContainer<>("postgres:16-alpine");

    @Autowired
    WidgetRepository repo;

    @Test
    void persists_and_reads_back() {
        var saved = repo.save(new Widget("alpha"));
        assertThat(saved.getId()).isNotNull();
        assertThat(repo.findAll()).extracting(Widget::getName).contains("alpha");
    }
}
