run "positive_01_existing_zone_minimal" {
  command = plan

  variables {
    create_zone      = false
    existing_zone_id = "Z111111111111111"
  }
}

run "positive_02_create_zone_with_association_and_authorization" {
  command = plan

  variables {
    create_zone      = true
    existing_zone_id = null
    zone_name        = "route53-private-test.corp.internal"
    zone_vpc_id      = "vpc-11111111111111111"
    zone_vpc_region  = "us-east-2"

    associations = {
      shared = {
        vpc_id     = "vpc-22222222222222222"
        vpc_region = "us-east-2"
      }
    }

    association_authorizations = {
      cross_account = {
        vpc_id     = "vpc-33333333333333333"
        vpc_region = "us-east-2"
      }
    }
  }
}

run "positive_03_existing_zone_with_health_checks_and_failover_records" {
  command = plan

  variables {
    create_zone      = false
    existing_zone_id = "Z222222222222222"

    health_checks = {
      api = {
        type          = "HTTPS"
        fqdn          = "example.com"
        port          = 443
        resource_path = "/health"
      }
    }

    records = {
      api_primary = {
        name             = "api"
        type             = "A"
        ttl              = 120
        records          = ["10.21.1.42"]
        set_identifier   = "primary"
        health_check_key = "api"
        failover_routing_policy = {
          type = "PRIMARY"
        }
      }
      api_secondary = {
        name           = "api"
        type           = "A"
        ttl            = 120
        records        = ["10.21.1.43"]
        set_identifier = "secondary"
        failover_routing_policy = {
          type = "SECONDARY"
        }
      }
    }
  }
}

run "negative_01_existing_zone_id_required_when_create_zone_false" {
  command = plan

  variables {
    create_zone      = false
    existing_zone_id = null
  }

  expect_failures = [var.create_zone]
}

run "negative_02_existing_zone_id_forbidden_when_create_zone_true" {
  command = plan

  variables {
    create_zone      = true
    existing_zone_id = "Z333333333333333"
    zone_name        = "create-zone-invalid.corp.internal"
    zone_vpc_id      = "vpc-44444444444444444"
    zone_vpc_region  = "us-east-2"
  }

  expect_failures = [var.create_zone]
}

run "negative_03_record_cannot_set_both_health_check_id_and_key" {
  command = plan

  variables {
    create_zone      = false
    existing_zone_id = "Z444444444444444"

    health_checks = {
      api = {
        type          = "HTTPS"
        fqdn          = "example.com"
        port          = 443
        resource_path = "/"
      }
    }

    records = {
      invalid = {
        name             = "api"
        type             = "A"
        ttl              = 120
        records          = ["10.0.0.10"]
        health_check_id  = "d57f12b5-5e7a-4dd8-9ee8-2b5e09eda6be"
        health_check_key = "api"
        failover_routing_policy = {
          type = "PRIMARY"
        }
      }
    }
  }

  expect_failures = [var.records]
}

run "negative_04_record_health_check_key_must_exist" {
  command = plan

  variables {
    create_zone      = false
    existing_zone_id = "Z555555555555555"

    health_checks = {}

    records = {
      invalid = {
        name             = "api"
        type             = "A"
        ttl              = 120
        records          = ["10.0.0.10"]
        health_check_key = "missing"
        failover_routing_policy = {
          type = "PRIMARY"
        }
      }
    }
  }

  expect_failures = [var.records]
}

run "negative_05_record_with_health_check_requires_routing_policy" {
  command = plan

  variables {
    create_zone      = false
    existing_zone_id = "Z666666666666666"

    health_checks = {
      api = {
        type          = "HTTPS"
        fqdn          = "example.com"
        port          = 443
        resource_path = "/"
      }
    }

    records = {
      invalid = {
        name             = "api"
        type             = "A"
        ttl              = 120
        records          = ["10.0.0.10"]
        health_check_key = "api"
      }
    }
  }

  expect_failures = [var.records]
}
