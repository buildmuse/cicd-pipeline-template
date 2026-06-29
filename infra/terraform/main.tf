terraform {
  required_version = ">= 1.9"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.70" }
  }
  # Remote state — backend key is set at init time
  # (`-backend-config="key=staging.tfstate"`), so the same module serves all envs.
  backend "s3" {
    bucket         = "opspuls-tf-state"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "opspuls-tf-locks"
  }
}

provider "aws" {
  region = var.region
}

# ECS Fargate service running the SHA-tagged image. Image is an input —
# never hardcoded — so the same module deploys staging and prod.
resource "aws_ecs_task_definition" "app" {
  family                   = "${var.service_name}-${var.environment}"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = var.execution_role_arn
  task_role_arn            = var.task_role_arn

  container_definitions = jsonencode([
    {
      name      = var.service_name
      image     = var.image
      essential = true
      portMappings = [{ containerPort = 8080, protocol = "tcp" }]
      # Secrets pulled at runtime from Secrets Manager — never baked in.
      secrets = [
        { name = "DB_URL",      valueFrom = "${var.secrets_arn}:url::" },
        { name = "DB_USER",     valueFrom = "${var.secrets_arn}:user::" },
        { name = "DB_PASSWORD", valueFrom = "${var.secrets_arn}:pass::" },
      ]
      environment = [
        { name = "SPRING_PROFILES_ACTIVE", value = var.environment },
        { name = "GIT_SHA",                value = var.image }
      ]
      healthCheck = {
        command  = ["CMD-SHELL", "wget -qO- http://localhost:8080/actuator/health/liveness || exit 1"]
        interval = 30
        timeout  = 5
        retries  = 3
      }
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = "/ecs/${var.service_name}-${var.environment}"
          awslogs-region        = var.region
          awslogs-stream-prefix = var.service_name
        }
      }
    }
  ])
}

resource "aws_ecs_service" "app" {
  name            = "${var.service_name}-${var.environment}"
  cluster         = var.cluster_arn
  task_definition = aws_ecs_task_definition.app.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"

  deployment_controller { type = "CODE_DEPLOY" }    # enables blue/green

  network_configuration {
    subnets         = var.subnet_ids
    security_groups = [var.security_group_id]
  }

  load_balancer {
    target_group_arn = var.blue_target_group_arn
    container_name   = var.service_name
    container_port   = 8080
  }

  lifecycle {
    ignore_changes = [task_definition, load_balancer]   # CodeDeploy manages flips
  }
}
