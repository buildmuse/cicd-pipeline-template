package com.example.cicd;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/widgets")
public class WidgetController {

    private final WidgetRepository repo;

    public WidgetController(WidgetRepository repo) {
        this.repo = repo;
    }

    @GetMapping
    public List<Widget> list() {
        return repo.findAll();
    }

    @PostMapping
    public Widget create(@RequestBody CreateWidgetRequest req) {
        return repo.save(new Widget(req.name()));
    }

    public record CreateWidgetRequest(String name) {}
}
