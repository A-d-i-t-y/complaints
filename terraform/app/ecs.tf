resource "aws_cloudwatch_log_group" "ecs" {
  name              = "/ecs/${var.project}-app"
  retention_in_days = 1
}

resource "aws_ecs_cluster" "this" {
  name = "${var.project}-app-cluster"
}

resource "aws_ecs_task_definition" "this" {
  family                   = "${var.project}-app-task"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 256
  memory                   = 1024
  execution_role_arn       = aws_iam_role.ecs_execution.arn

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  container_definitions = jsonencode([
    {
      name         = "api"
      image        = "${local.ecr_urls["api"]}:${var.image_tag}"
      essential    = true
      portMappings = [{ containerPort = 5000, protocol = "tcp" }]
      environment  = [{ name = "PORT", value = "5000" }]
      secrets = [
        { name = "DATABASE_URL", valueFrom = aws_ssm_parameter.database_url.arn }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs.name
          "awslogs-region"        = var.region
          "awslogs-stream-prefix" = "api"
        }
      }
    },
    {
      name         = "web"
      image        = "${local.ecr_urls["web"]}:${var.image_tag}"
      essential    = true
      portMappings = [{ containerPort = 80, protocol = "tcp" }]
      environment  = [{ name = "API_UPSTREAM", value = "127.0.0.1:5000" }]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs.name
          "awslogs-region"        = var.region
          "awslogs-stream-prefix" = "web"
        }
      }
    }
  ])
}

resource "aws_ecs_service" "this" {
  name            = "${var.project}-app-service"
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.this.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"

  health_check_grace_period_seconds = 120

  # Roll back automatically if new tasks keep failing
  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  # Public subnets + public IP because this lab has no NAT gateway.
  # The ECS security group still only accepts traffic from the ALB.
  network_configuration {
    subnets          = local.public_subnet_ids
    security_groups  = [aws_security_group.ecs.id]
    assign_public_ip = true
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.web.arn
    container_name   = "web"
    container_port   = 80
  }

  depends_on = [aws_lb_listener.http]

  # CI deploys new task definition revisions; Terraform must not revert them
  lifecycle {
    ignore_changes = [task_definition]
  }
}
