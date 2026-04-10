# tf-aws-module_collection-route53_private_hosted_zone

[![License](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](https://opensource.org/licenses/Apache-2.0)

## Overview

This module composes Launch module-library and AWS Route53 primitive modules to manage private hosted zone patterns in a single root module.

It supports:

- Creating a private Route53 hosted zone or using an existing private hosted zone ID
- Creating additional same-account VPC associations
- Creating zone-account-side VPC association authorizations for cross-account workflows
- Creating Route53 health checks
- Creating Route53 records, including references to module-managed health checks

## Module Composition

- `terraform.registry.launch.nttdata.com/module_library/resource_name/launch`
- `terraform.registry.launch.nttdata.com/module_primitive/route53_zone/aws`
- `terraform.registry.launch.nttdata.com/module_primitive/route53_zone_association/aws`
- `terraform.registry.launch.nttdata.com/module_primitive/route53_vpc_association_authorization/aws`
- `terraform.registry.launch.nttdata.com/module_primitive/route53_health_check/aws`
- `terraform.registry.launch.nttdata.com/module_primitive/route53_record/aws`

## Usage

```hcl
module "route53_private_hosted_zone" {
  source = "terraform.registry.launch.nttdata.com/module_collection/route53_private_hosted_zone/aws"

  create_zone       = true
  zone_domain       = "corp.internal"
  zone_vpc_id       = "vpc-0123456789abcdef0"
  zone_force_destroy = true

  associations = {
    shared = {
      vpc_id = "vpc-11111111111111111"
    }
  }

  association_authorizations = {
    cross_account = {
      vpc_id = "vpc-22222222222222222"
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
    Owner       = "platform"
  }
}
```

## Example

See [`examples/complete`](./examples/complete) for a full working composition that enables zone creation, extra association, authorization, health check, and record creation.

## Tests

- `make check` runs:
  - Terraform lint/validate, policy checks, Terratest suites
  - `terraform test` plan-only input validation scenarios from `tests/terraform`
- The `terraform test` suite includes progressive positive and negative input sets to validate variable constraints and composition wiring without applying infrastructure.

<!-- BEGINNING OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
## Requirements

| Name | Version |
|------|---------|
| terraform | ~> 1.10 |
| aws | >= 5.0, < 7.0 |

## Modules

| Name | Source | Version |
|------|--------|---------|
| resource_names | terraform.registry.launch.nttdata.com/module_library/resource_name/launch | ~> 2.0 |
| route53_zone | terraform.registry.launch.nttdata.com/module_primitive/route53_zone/aws | ~> 0.1 |
| route53_zone_association | terraform.registry.launch.nttdata.com/module_primitive/route53_zone_association/aws | ~> 0.1 |
| route53_vpc_association_authorization | terraform.registry.launch.nttdata.com/module_primitive/route53_vpc_association_authorization/aws | ~> 0.1 |
| route53_health_check | terraform.registry.launch.nttdata.com/module_primitive/route53_health_check/aws | ~> 0.1 |
| route53_record | terraform.registry.launch.nttdata.com/module_primitive/route53_record/aws | ~> 0.1 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| create_zone | Whether to create the private hosted zone. | bool | true | no |
| existing_zone_id | Existing private hosted zone ID to use when create_zone is false. | string | null | no |
| zone_name | Optional explicit hosted zone name. | string | null | no |
| zone_domain | Domain suffix appended to generated hosted zone names when zone_name is null. | string | "internal" | no |
| zone_vpc_id | VPC ID used for initial private zone association when create_zone is true. | string | null | no |
| associations | Additional VPC associations to create for the private hosted zone. | map(object) | {} | no |
| association_authorizations | VPC association authorizations to create for cross-account workflows. | map(object) | {} | no |
| health_checks | Route53 health checks to create, keyed by logical name. | map(object) | {} | no |
| default_health_check_regions | Default health-check regions used when a health check omits regions. | list(string) | ["us-east-1","us-west-2","eu-west-1"] | no |
| records | Route53 record definitions to create, keyed by logical name. | map(object) | {} | no |
| tags | Tags applied to taggable resources created by this module. | map(string) | {} | no |

## Outputs

| Name | Description |
|------|-------------|
| zone_id | Effective hosted zone ID used by this module. |
| zone_name | Hosted zone name when this module creates the zone. |
| zone_arn | Hosted zone ARN when this module creates the zone. |
| zone_association_ids | Map of additional zone association IDs keyed by associations key. |
| zone_association_authorization_ids | Map of VPC association authorization IDs keyed by association_authorizations key. |
| health_check_ids | Map of Route53 health check IDs keyed by health_checks key. |
| health_check_arns | Map of Route53 health check ARNs keyed by health_checks key. |
| record_ids | Map of Route53 record IDs keyed by records key. |
| record_fqdns | Map of Route53 record FQDNs keyed by records key. |
<!-- END OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
