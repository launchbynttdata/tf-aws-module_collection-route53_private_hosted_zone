# Complete Example

This example deploys a private Route53 hosted zone module with:

- Zone creation in a dedicated VPC
- One additional same-account VPC association
- One cross-account association authorization object
- One Route53 health check
- One Route53 `A` record that references the created health check

## Usage

```hcl
module "route53_private_hosted_zone" {
  source = "../.."

  create_zone        = true
  zone_vpc_id        = module.zone_vpc.vpc_id
  zone_domain        = "corp.internal"
  zone_force_destroy = true

  associations = {
    shared = {
      vpc_id = module.association_vpc.vpc_id
    }
  }

  association_authorizations = {
    cross_account = {
      vpc_id = module.authorized_vpc.vpc_id
    }
  }

  health_checks = {
    api = {
      type          = "HTTPS"
      fqdn          = "example.com"
      port          = 443
      resource_path = "/"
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

  tags = {
    Environment = "test"
    Owner       = "terratest"
  }
}
```
