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

output "zone_id" {
  description = "Effective hosted zone ID used by this module."
  value       = local.effective_zone_id
}

output "zone_name" {
  description = "Hosted zone name when this module creates the zone; null when using existing_zone_id."
  value       = var.create_zone ? module.route53_zone[0].name : null
}

output "zone_arn" {
  description = "Hosted zone ARN when this module creates the zone; null when using existing_zone_id."
  value       = var.create_zone ? module.route53_zone[0].arn : null
}

output "zone_association_ids" {
  description = "Map of aws_route53_zone_association IDs keyed by associations map key. Only populated for entries that route through aws_route53_zone_association (cross_account_accepter = true or create_zone = false). Same-account entries attached directly on the zone are not represented here; see zone_vpc_association_ids."
  value       = { for k, v in module.route53_zone_association : k => v.id }
}

output "zone_vpc_association_ids" {
  description = "List of VPC IDs attached directly to the hosted zone (owner VPC plus same-account entries from var.associations). Empty when create_zone is false."
  value = var.create_zone ? distinct(concat(
    var.zone_vpc_id == null ? [] : [var.zone_vpc_id],
    [for a in local.vpc_associations_list : a.vpc_id],
  )) : []
}

output "zone_association_authorization_ids" {
  description = "Map of VPC association authorization IDs keyed by association_authorizations map key."
  value       = { for k, v in module.route53_vpc_association_authorization : k => v.id }
}

output "health_check_ids" {
  description = "Map of Route53 health check IDs keyed by health_checks map key."
  value       = { for k, v in module.route53_health_check : k => v.id }
}

output "health_check_arns" {
  description = "Map of Route53 health check ARNs keyed by health_checks map key."
  value       = { for k, v in module.route53_health_check : k => v.arn }
}

output "record_ids" {
  description = "Map of Route53 record IDs keyed by records map key."
  value       = { for k, v in module.route53_record : k => v.id }
}

output "record_fqdns" {
  description = "Map of Route53 record FQDNs keyed by records map key."
  value       = { for k, v in module.route53_record : k => v.fqdn }
}
