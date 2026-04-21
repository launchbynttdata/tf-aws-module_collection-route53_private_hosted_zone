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

## Upgrading to primitive `route53_zone` v1.0.0

This module now consumes `module_primitive/route53_zone/aws` `~> 1.0`, which accepts a
`vpc_associations` list and attaches multiple VPCs as nested `vpc {}` blocks on the
`aws_route53_zone` resource itself. As a result:

- Same-account entries in `var.associations` (the default, `cross_account_accepter = false`)
  are no longer created as separate `aws_route53_zone_association` resources. They are merged
  with the zone owner VPC and rendered on the zone resource. This removes the perpetual
  `aws_route53_zone_association` add/remove diff that surfaced when an in-account association
  VPC was listed on the zone by the AWS API.
- Cross-account accepter-side associations (where this account does not own the zone and must
  consume an authorization) must set `cross_account_accepter = true` on the entry. Those
  continue to use `aws_route53_zone_association` via the `route53_zone_association` primitive.
- When `create_zone = false`, the zone resource is not managed here, so every entry in
  `var.associations` falls back to `aws_route53_zone_association` regardless of
  `cross_account_accepter`.
- `timeouts` on an `associations` entry is only meaningful for the fall-back path
  (`cross_account_accepter = true` or `create_zone = false`). Setting `timeouts` on an
  in-account entry is rejected by a variable validation.

### One-time Terraform address change

Upgrading an existing deployment that was using the old single-VPC shape (state under
`module.<collection_label>.module.route53_zone[0].aws_route53_zone.zone.vpc["0"]` plus
`module.<collection_label>.module.route53_zone_association["<key>"].aws_route53_zone_association.this`)
will produce a one-time plan that:

1. Destroys each same-account `aws_route53_zone_association.this`.
2. Adds nested `aws_route53_zone.zone.vpc["<vpc-id>"]` blocks for the zone owner VPC and each
   same-account entry on the primitive.

The Route53 service representation is unchanged (the VPCs remain associated with the zone
throughout), but Terraform has to reconcile addresses. If you want to avoid the address
churn, add `moved` blocks in your **root** configuration using literal addresses specific to
your deployment — see the
[primitive module README](https://github.com/launchbynttdata/tf-aws-module_primitive-route53_zone#upgrade-impact-private-zone-vpc-nested-blocks)
for a worked example. This collection does not ship `moved` blocks because they depend on
the root module label you use.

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

  # Same-account entries attach directly on the hosted zone via the primitive's
  # vpc_associations input (cross_account_accepter defaults to false).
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

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | ~> 1.10 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 5.0, < 7.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | 5.100.0 |

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_resource_names"></a> [resource\_names](#module\_resource\_names) | terraform.registry.launch.nttdata.com/module_library/resource_name/launch | ~> 2.0 |
| <a name="module_route53_zone"></a> [route53\_zone](#module\_route53\_zone) | terraform.registry.launch.nttdata.com/module_primitive/route53_zone/aws | ~> 1.0 |
| <a name="module_route53_zone_association"></a> [route53\_zone\_association](#module\_route53\_zone\_association) | terraform.registry.launch.nttdata.com/module_primitive/route53_zone_association/aws | ~> 0.1 |
| <a name="module_route53_vpc_association_authorization"></a> [route53\_vpc\_association\_authorization](#module\_route53\_vpc\_association\_authorization) | terraform.registry.launch.nttdata.com/module_primitive/route53_vpc_association_authorization/aws | ~> 0.1 |
| <a name="module_route53_health_check"></a> [route53\_health\_check](#module\_route53\_health\_check) | terraform.registry.launch.nttdata.com/module_primitive/route53_health_check/aws | ~> 0.1 |
| <a name="module_route53_record"></a> [route53\_record](#module\_route53\_record) | terraform.registry.launch.nttdata.com/module_primitive/route53_record/aws | ~> 0.1 |

## Resources

| Name | Type |
|------|------|
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_logical_product_family"></a> [logical\_product\_family](#input\_logical\_product\_family) | Name of the product family for resource naming. | `string` | `"launch"` | no |
| <a name="input_logical_product_service"></a> [logical\_product\_service](#input\_logical\_product\_service) | Name of the product service for resource naming. | `string` | `"dns"` | no |
| <a name="input_class_env"></a> [class\_env](#input\_class\_env) | Environment class for resource naming (for example: dev, qa, prod). | `string` | `"dev"` | no |
| <a name="input_instance_env"></a> [instance\_env](#input\_instance\_env) | Environment instance number for resource naming. | `number` | `0` | no |
| <a name="input_instance_resource"></a> [instance\_resource](#input\_instance\_resource) | Resource instance number for resource naming. | `number` | `0` | no |
| <a name="input_resource_names_map"></a> [resource\_names\_map](#input\_resource\_names\_map) | Map consumed by the resource naming module. | <pre>map(object({<br/>    name       = string<br/>    max_length = optional(number, 60)<br/>  }))</pre> | <pre>{<br/>  "health_check": {<br/>    "max_length": 64,<br/>    "name": "r53hc"<br/>  },<br/>  "hosted_zone": {<br/>    "max_length": 63,<br/>    "name": "r53z"<br/>  },<br/>  "record": {<br/>    "max_length": 63,<br/>    "name": "r53rec"<br/>  }<br/>}</pre> | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to taggable resources created by this module. | `map(string)` | `{}` | no |
| <a name="input_create_zone"></a> [create\_zone](#input\_create\_zone) | Whether to create the private hosted zone. | `bool` | `true` | no |
| <a name="input_existing_zone_id"></a> [existing\_zone\_id](#input\_existing\_zone\_id) | Existing private hosted zone ID to use when create\_zone is false. | `string` | `null` | no |
| <a name="input_zone_name"></a> [zone\_name](#input\_zone\_name) | Optional explicit hosted zone name. If null, a name is generated from resource\_names\_map.hosted\_zone and zone\_domain. | `string` | `null` | no |
| <a name="input_zone_domain"></a> [zone\_domain](#input\_zone\_domain) | Domain suffix appended to generated hosted zone names when zone\_name is null. | `string` | `"internal"` | no |
| <a name="input_zone_comment"></a> [zone\_comment](#input\_zone\_comment) | Comment applied to the hosted zone when create\_zone is true. | `string` | `null` | no |
| <a name="input_zone_vpc_id"></a> [zone\_vpc\_id](#input\_zone\_vpc\_id) | VPC ID used for initial private zone association when create\_zone is true. | `string` | `null` | no |
| <a name="input_zone_vpc_region"></a> [zone\_vpc\_region](#input\_zone\_vpc\_region) | VPC region for the initial zone association when create\_zone is true. | `string` | `null` | no |
| <a name="input_zone_force_destroy"></a> [zone\_force\_destroy](#input\_zone\_force\_destroy) | Whether to destroy all records in the hosted zone during destroy when create\_zone is true. | `bool` | `false` | no |
| <a name="input_associations"></a> [associations](#input\_associations) | Additional VPC associations for the private hosted zone, keyed by logical name.<br/><br/>When create\_zone is true, same-account entries (cross\_account\_accepter = false, the default)<br/>are attached directly on the zone via the primitive's vpc\_associations input, which avoids the<br/>perpetual-diff/idempotency behavior caused by managing them as separate<br/>aws\_route53\_zone\_association resources.<br/><br/>Entries with cross\_account\_accepter = true continue to use aws\_route53\_zone\_association; use<br/>this when the VPC is owned by a different account that has authorized this zone for<br/>association. When create\_zone is false (existing\_zone\_id provided), the collection cannot set<br/>the zone's nested vpc blocks, so every entry falls back to aws\_route53\_zone\_association<br/>regardless of cross\_account\_accepter.<br/><br/>timeouts is only meaningful for entries that go through aws\_route53\_zone\_association (either<br/>cross\_account\_accepter = true or create\_zone = false). | <pre>map(object({<br/>    vpc_id                 = string<br/>    vpc_region             = optional(string)<br/>    cross_account_accepter = optional(bool, false)<br/>    timeouts = optional(object({<br/>      create = optional(string)<br/>      delete = optional(string)<br/>    }))<br/>  }))</pre> | `{}` | no |
| <a name="input_association_authorizations"></a> [association\_authorizations](#input\_association\_authorizations) | VPC association authorizations to create in the zone-owning account for cross-account association workflows. | <pre>map(object({<br/>    vpc_id     = string<br/>    vpc_region = optional(string)<br/>  }))</pre> | `{}` | no |
| <a name="input_health_checks"></a> [health\_checks](#input\_health\_checks) | Route53 health checks to create, keyed by logical name. | <pre>map(object({<br/>    type                            = string<br/>    fqdn                            = optional(string)<br/>    ip_address                      = optional(string)<br/>    port                            = optional(number)<br/>    request_interval                = optional(number)<br/>    failure_threshold               = optional(number)<br/>    resource_path                   = optional(string)<br/>    search_string                   = optional(string)<br/>    measure_latency                 = optional(bool)<br/>    invert_healthcheck              = optional(bool)<br/>    disabled                        = optional(bool)<br/>    enable_sni                      = optional(bool)<br/>    child_healthchecks              = optional(set(string))<br/>    child_health_threshold          = optional(number)<br/>    cloudwatch_alarm_name           = optional(string)<br/>    cloudwatch_alarm_region         = optional(string)<br/>    insufficient_data_health_status = optional(string)<br/>    regions                         = optional(set(string))<br/>    reference_name                  = optional(string)<br/>    routing_control_arn             = optional(string)<br/>    tags                            = optional(map(string), {})<br/>    triggers                        = optional(map(string))<br/>  }))</pre> | `{}` | no |
| <a name="input_default_health_check_regions"></a> [default\_health\_check\_regions](#input\_default\_health\_check\_regions) | Default Route53 health check regions used when a health check does not set regions. | `list(string)` | <pre>[<br/>  "us-east-1",<br/>  "us-west-2",<br/>  "eu-west-1"<br/>]</pre> | no |
| <a name="input_records"></a> [records](#input\_records) | Route53 record definitions to create in the hosted zone, keyed by logical name. | <pre>map(object({<br/>    name    = string<br/>    type    = string<br/>    ttl     = optional(number)<br/>    records = optional(list(string))<br/>    alias = optional(object({<br/>      name                   = string<br/>      zone_id                = string<br/>      evaluate_target_health = optional(bool, false)<br/>    }))<br/>    set_identifier                   = optional(string)<br/>    health_check_id                  = optional(string)<br/>    health_check_key                 = optional(string)<br/>    allow_overwrite                  = optional(bool, false)<br/>    multivalue_answer_routing_policy = optional(bool)<br/>    weighted_routing_policy = optional(object({<br/>      weight = number<br/>    }))<br/>    failover_routing_policy = optional(object({<br/>      type = string<br/>    }))<br/>    geolocation_routing_policy = optional(object({<br/>      continent   = optional(string)<br/>      country     = optional(string)<br/>      subdivision = optional(string)<br/>    }))<br/>    geoproximity_routing_policy = optional(object({<br/>      aws_region       = optional(string)<br/>      bias             = optional(number)<br/>      local_zone_group = optional(string)<br/>      coordinates = optional(list(object({<br/>        latitude  = string<br/>        longitude = string<br/>      })))<br/>    }))<br/>    latency_routing_policy = optional(object({<br/>      region = string<br/>    }))<br/>    cidr_routing_policy = optional(object({<br/>      collection_id = string<br/>      location_name = optional(string)<br/>    }))<br/>    timeouts = optional(object({<br/>      create = optional(string)<br/>      update = optional(string)<br/>      delete = optional(string)<br/>    }))<br/>  }))</pre> | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_zone_id"></a> [zone\_id](#output\_zone\_id) | Effective hosted zone ID used by this module. |
| <a name="output_zone_name"></a> [zone\_name](#output\_zone\_name) | Hosted zone name when this module creates the zone; null when using existing\_zone\_id. |
| <a name="output_zone_arn"></a> [zone\_arn](#output\_zone\_arn) | Hosted zone ARN when this module creates the zone; null when using existing\_zone\_id. |
| <a name="output_zone_association_ids"></a> [zone\_association\_ids](#output\_zone\_association\_ids) | Map of aws\_route53\_zone\_association IDs keyed by associations map key. Only populated for entries that route through aws\_route53\_zone\_association (cross\_account\_accepter = true or create\_zone = false). Same-account entries attached directly on the zone are not represented here; see zone\_vpc\_association\_ids. |
| <a name="output_zone_vpc_association_ids"></a> [zone\_vpc\_association\_ids](#output\_zone\_vpc\_association\_ids) | List of VPC IDs attached directly to the hosted zone (owner VPC plus same-account entries from var.associations). Empty when create\_zone is false. |
| <a name="output_zone_association_authorization_ids"></a> [zone\_association\_authorization\_ids](#output\_zone\_association\_authorization\_ids) | Map of VPC association authorization IDs keyed by association\_authorizations map key. |
| <a name="output_health_check_ids"></a> [health\_check\_ids](#output\_health\_check\_ids) | Map of Route53 health check IDs keyed by health\_checks map key. |
| <a name="output_health_check_arns"></a> [health\_check\_arns](#output\_health\_check\_arns) | Map of Route53 health check ARNs keyed by health\_checks map key. |
| <a name="output_record_ids"></a> [record\_ids](#output\_record\_ids) | Map of Route53 record IDs keyed by records map key. |
| <a name="output_record_fqdns"></a> [record\_fqdns](#output\_record\_fqdns) | Map of Route53 record FQDNs keyed by records map key. |
<!-- END_TF_DOCS -->
