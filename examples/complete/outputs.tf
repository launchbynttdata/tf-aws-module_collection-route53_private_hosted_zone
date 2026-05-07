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
  description = "Hosted zone ID managed by the module."
  value       = module.route53_private_hosted_zone.zone_id
}

output "zone_name" {
  description = "Hosted zone name managed by the module."
  value       = module.route53_private_hosted_zone.zone_name
}

output "zone_arn" {
  description = "Hosted zone ARN managed by the module."
  value       = module.route53_private_hosted_zone.zone_arn
}

output "zone_vpc_id" {
  description = "Zone owner VPC ID."
  value       = module.zone_vpc.vpc_id
}

output "association_vpc_id" {
  description = "Additional associated VPC ID."
  value       = module.association_vpc.vpc_id
}

output "authorized_vpc_id" {
  description = "Authorized VPC ID for cross-account association workflow."
  value       = module.authorized_vpc.vpc_id
}

output "associated_vpc_ids" {
  description = "VPCs associated with the hosted zone (owner + same-account associations)."
  value       = module.route53_private_hosted_zone.zone_vpc_association_ids
}

output "association_authorization_id" {
  description = "Route53 association authorization ID."
  value       = module.route53_private_hosted_zone.zone_association_authorization_ids["cross_account"]
}

output "health_check_id" {
  description = "Route53 health check ID created by the module."
  value       = module.route53_private_hosted_zone.health_check_ids["api"]
}

output "health_check_arn" {
  description = "Route53 health check ARN created by the module."
  value       = module.route53_private_hosted_zone.health_check_arns["api"]
}

output "record_id" {
  description = "Route53 record ID created by the module."
  value       = module.route53_private_hosted_zone.record_ids["api_primary"]
}

output "record_fqdn" {
  description = "Route53 record FQDN created by the module."
  value       = module.route53_private_hosted_zone.record_fqdns["api_primary"]
}

output "record_name" {
  description = "Expected record name from test input."
  value       = var.record_name
}

output "record_type" {
  description = "Expected record type from test input."
  value       = var.record_type
}

output "record_value" {
  description = "Expected PRIMARY record value from test input."
  value       = var.record_value
}

output "record_ttl" {
  description = "Expected record TTL from test input."
  value       = var.record_ttl
}

output "health_check_type" {
  description = "Expected health check type from test input."
  value       = var.health_check_type
}

output "health_check_fqdn" {
  description = "Expected health check FQDN from test input."
  value       = var.health_check_fqdn
}
