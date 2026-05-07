// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

data "aws_region" "current" {}

module "resource_names" {
  source  = "terraform.registry.launch.nttdata.com/module_library/resource_name/launch"
  version = "~> 2.0"

  for_each = var.resource_names_map

  logical_product_family  = var.logical_product_family
  logical_product_service = var.logical_product_service
  class_env               = var.class_env
  instance_env            = var.instance_env
  instance_resource       = var.instance_resource
  cloud_resource_type     = each.value.name
  maximum_length          = each.value.max_length
  region                  = join("", split("-", data.aws_region.current.name))
}

locals {
  generated_zone_name = format("%s.%s", module.resource_names["hosted_zone"].dns_compliant_minimal_random_suffix, var.zone_domain)
  effective_zone_name = coalesce(var.zone_name, local.generated_zone_name)
  effective_zone_id   = var.create_zone ? module.route53_zone[0].zone_id : var.existing_zone_id

  # vpc_associations on the primitive can only be set when this module creates the zone.
  # When create_zone is false, all associations fall back to aws_route53_zone_association.
  in_account_association_allowed = var.create_zone

  vpc_associations_list = [
    for k, v in var.associations : {
      vpc_id     = v.vpc_id
      vpc_region = coalesce(v.vpc_region, data.aws_region.current.name)
    }
    if local.in_account_association_allowed && !coalesce(v.cross_account_accepter, false)
  ]

  zone_association_entries = {
    for k, v in var.associations : k => v
    if !local.in_account_association_allowed || coalesce(v.cross_account_accepter, false)
  }
}

module "route53_zone" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/route53_zone/aws"
  version = "~> 1.0"
  count   = var.create_zone ? 1 : 0

  name             = local.effective_zone_name
  comment          = var.zone_comment
  tags             = var.tags
  vpc_id           = var.zone_vpc_id
  vpc_region       = coalesce(var.zone_vpc_region, data.aws_region.current.name)
  vpc_associations = local.vpc_associations_list
  force_destroy    = var.zone_force_destroy
}

module "route53_zone_association" {
  source   = "terraform.registry.launch.nttdata.com/module_primitive/route53_zone_association/aws"
  version  = "~> 0.1"
  for_each = local.zone_association_entries

  zone_id    = local.effective_zone_id
  vpc_id     = each.value.vpc_id
  vpc_region = coalesce(each.value.vpc_region, data.aws_region.current.name)
  timeouts   = each.value.timeouts
}

module "route53_vpc_association_authorization" {
  source   = "terraform.registry.launch.nttdata.com/module_primitive/route53_vpc_association_authorization/aws"
  version  = "~> 0.1"
  for_each = var.association_authorizations

  zone_id    = local.effective_zone_id
  vpc_id     = each.value.vpc_id
  vpc_region = coalesce(each.value.vpc_region, data.aws_region.current.name)
}

module "route53_health_check" {
  source   = "terraform.registry.launch.nttdata.com/module_primitive/route53_health_check/aws"
  version  = "~> 0.1"
  for_each = var.health_checks

  type       = each.value.type
  fqdn       = each.value.fqdn
  ip_address = each.value.ip_address
  port       = each.value.port
  # HTTP and TCP health checks use AWS-compatible defaults when callers omit values; other types pass through explicit input.
  request_interval = contains(["HTTP", "HTTPS", "HTTP_STR_MATCH", "HTTPS_STR_MATCH", "TCP"], each.value.type) ? (
    coalesce(each.value.request_interval, 30)
  ) : each.value.request_interval
  failure_threshold = contains(["HTTP", "HTTPS", "HTTP_STR_MATCH", "HTTPS_STR_MATCH", "TCP"], each.value.type) ? (
    coalesce(each.value.failure_threshold, 3)
  ) : each.value.failure_threshold
  resource_path      = each.value.resource_path
  search_string      = each.value.search_string
  measure_latency    = coalesce(each.value.measure_latency, false)
  invert_healthcheck = coalesce(each.value.invert_healthcheck, false)
  disabled           = coalesce(each.value.disabled, false)
  enable_sni = contains(["HTTPS", "HTTPS_STR_MATCH"], each.value.type) ? (
    coalesce(each.value.enable_sni, true)
  ) : each.value.enable_sni
  child_healthchecks              = each.value.child_healthchecks
  child_health_threshold          = each.value.child_health_threshold
  cloudwatch_alarm_name           = each.value.cloudwatch_alarm_name
  cloudwatch_alarm_region         = each.value.cloudwatch_alarm_region
  insufficient_data_health_status = each.value.insufficient_data_health_status
  # The upstream primitive currently validates regions with length(var.regions),
  # so passing null can fail validation. Provide a non-null default set.
  regions             = coalesce(each.value.regions, toset(var.default_health_check_regions))
  reference_name      = each.value.reference_name
  routing_control_arn = each.value.routing_control_arn
  tags                = merge(var.tags, each.value.tags)
  triggers            = coalesce(each.value.triggers, {})
}

module "route53_record" {
  source   = "terraform.registry.launch.nttdata.com/module_primitive/route53_record/aws"
  version  = "~> 0.1"
  for_each = var.records

  zone_id = local.effective_zone_id
  name    = each.value.name
  type    = each.value.type
  ttl     = each.value.ttl
  records = each.value.records
  alias   = each.value.alias

  set_identifier = each.value.set_identifier
  health_check_id = (
    try(each.value.health_check_id, null) != null ? each.value.health_check_id :
    (try(each.value.health_check_key, null) != null ? try(module.route53_health_check[each.value.health_check_key].id, null) : null)
  )
  allow_overwrite                  = each.value.allow_overwrite
  multivalue_answer_routing_policy = each.value.multivalue_answer_routing_policy
  weighted_routing_policy          = each.value.weighted_routing_policy
  failover_routing_policy          = each.value.failover_routing_policy
  geolocation_routing_policy       = each.value.geolocation_routing_policy
  geoproximity_routing_policy      = each.value.geoproximity_routing_policy
  latency_routing_policy           = each.value.latency_routing_policy
  cidr_routing_policy              = each.value.cidr_routing_policy
  timeouts                         = each.value.timeouts
}
