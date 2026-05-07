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

variable "logical_product_family" {
  description = "Name of the product family for resource naming."
  type        = string
  default     = "launch"
}

variable "logical_product_service" {
  description = "Name of the product service for resource naming."
  type        = string
  default     = "dns"
}

variable "class_env" {
  description = "Environment class for resource naming (for example: dev, qa, prod)."
  type        = string
  default     = "dev"
}

variable "instance_env" {
  description = "Environment instance number for resource naming."
  type        = number
  default     = 0
}

variable "instance_resource" {
  description = "Resource instance number for resource naming."
  type        = number
  default     = 0
}

variable "resource_names_map" {
  description = "Map consumed by the resource naming module."
  type = map(object({
    name       = string
    max_length = optional(number, 60)
  }))
  default = {
    hosted_zone = {
      name       = "r53z"
      max_length = 63
    }
    health_check = {
      name       = "r53hc"
      max_length = 64
    }
    record = {
      name       = "r53rec"
      max_length = 63
    }
  }
}

variable "tags" {
  description = "Tags applied to taggable resources created by this module."
  type        = map(string)
  default     = {}
}

variable "create_zone" {
  description = "Whether to create the private hosted zone."
  type        = bool
  default     = true

  validation {
    condition     = (var.create_zone && var.existing_zone_id == null) || (!var.create_zone && var.existing_zone_id != null)
    error_message = "Exactly one of create_zone=true (with existing_zone_id=null) or create_zone=false (with a non-null existing_zone_id) must be set."
  }
}

variable "existing_zone_id" {
  description = "Existing private hosted zone ID to use when create_zone is false. When set, zone creation is skipped and VPC associations are managed with aws_route53_zone_association."
  type        = string
  default     = null
}

variable "zone_name" {
  description = "Optional explicit hosted zone name. If null, a name is generated from resource_names_map.hosted_zone and zone_domain."
  type        = string
  default     = null
}

variable "zone_domain" {
  description = "Domain suffix appended to generated hosted zone names when zone_name is null."
  type        = string
  default     = "internal"
}

variable "zone_comment" {
  description = "Comment applied to the hosted zone when create_zone is true."
  type        = string
  default     = null
}

variable "zone_vpc_id" {
  description = "VPC ID used for initial private zone association when create_zone is true."
  type        = string
  default     = null

  validation {
    condition     = !var.create_zone || var.zone_vpc_id != null
    error_message = "zone_vpc_id is required when create_zone is true because this module manages private hosted zones."
  }
}

variable "zone_vpc_region" {
  description = "VPC region for the initial zone association when create_zone is true."
  type        = string
  default     = null
}

variable "zone_force_destroy" {
  description = "Whether to destroy all records in the hosted zone during destroy when create_zone is true."
  type        = bool
  default     = false
}

variable "associations" {
  description = <<-EOT
    Additional VPC associations for the private hosted zone, keyed by logical name.

    When create_zone is true, same-account entries (cross_account_accepter = false, the default)
    are attached directly on the zone via the primitive's vpc_associations input, which avoids the
    perpetual-diff/idempotency behavior caused by managing them as separate
    aws_route53_zone_association resources.

    Entries with cross_account_accepter = true continue to use aws_route53_zone_association; use
    this when the VPC is owned by a different account that has authorized this zone for
    association. When create_zone is false (existing_zone_id provided), the collection cannot set
    the zone's nested vpc blocks, so every entry falls back to aws_route53_zone_association
    regardless of cross_account_accepter.

    timeouts is only meaningful for entries that go through aws_route53_zone_association (either
    cross_account_accepter = true or create_zone = false).
  EOT
  type = map(object({
    vpc_id                 = string
    vpc_region             = optional(string)
    cross_account_accepter = optional(bool, false)
    timeouts = optional(object({
      create = optional(string)
      delete = optional(string)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, v in var.associations : (
        !var.create_zone
        || coalesce(v.cross_account_accepter, false)
        || try(v.timeouts, null) == null
      )
    ])
    error_message = "associations[*].timeouts can only be set when cross_account_accepter = true or create_zone = false, because in-account entries are attached on the zone resource and do not use aws_route53_zone_association."
  }
}

variable "association_authorizations" {
  description = "VPC association authorizations to create in the zone-owning account for cross-account association workflows."
  type = map(object({
    vpc_id     = string
    vpc_region = optional(string)
  }))
  default = {}
}

variable "health_checks" {
  description = "Route53 health checks to create, keyed by logical name."
  type = map(object({
    type                            = string
    fqdn                            = optional(string)
    ip_address                      = optional(string)
    port                            = optional(number)
    request_interval                = optional(number)
    failure_threshold               = optional(number)
    resource_path                   = optional(string)
    search_string                   = optional(string)
    measure_latency                 = optional(bool)
    invert_healthcheck              = optional(bool)
    disabled                        = optional(bool)
    enable_sni                      = optional(bool)
    child_healthchecks              = optional(set(string))
    child_health_threshold          = optional(number)
    cloudwatch_alarm_name           = optional(string)
    cloudwatch_alarm_region         = optional(string)
    insufficient_data_health_status = optional(string)
    regions                         = optional(set(string))
    reference_name                  = optional(string)
    routing_control_arn             = optional(string)
    tags                            = optional(map(string), {})
    triggers                        = optional(map(string))
  }))
  default = {}
}

variable "default_health_check_regions" {
  description = "Default Route53 health check regions used when a health check does not set regions."
  type        = list(string)
  default     = ["us-east-1", "us-west-2", "eu-west-1"]

  validation {
    condition     = length(var.default_health_check_regions) >= 3
    error_message = "default_health_check_regions must contain at least three AWS regions (examples: us-east-1, us-west-2, eu-west-1)."
  }
}

variable "records" {
  description = "Route53 record definitions to create in the hosted zone, keyed by logical name."
  type = map(object({
    name    = string
    type    = string
    ttl     = optional(number)
    records = optional(list(string))
    alias = optional(object({
      name                   = string
      zone_id                = string
      evaluate_target_health = optional(bool, false)
    }))
    set_identifier                   = optional(string)
    health_check_id                  = optional(string)
    health_check_key                 = optional(string)
    allow_overwrite                  = optional(bool, false)
    multivalue_answer_routing_policy = optional(bool)
    weighted_routing_policy = optional(object({
      weight = number
    }))
    failover_routing_policy = optional(object({
      type = string
    }))
    geolocation_routing_policy = optional(object({
      continent   = optional(string)
      country     = optional(string)
      subdivision = optional(string)
    }))
    geoproximity_routing_policy = optional(object({
      aws_region       = optional(string)
      bias             = optional(number)
      local_zone_group = optional(string)
      coordinates = optional(list(object({
        latitude  = string
        longitude = string
      })))
    }))
    latency_routing_policy = optional(object({
      region = string
    }))
    cidr_routing_policy = optional(object({
      collection_id = string
      location_name = optional(string)
    }))
    timeouts = optional(object({
      create = optional(string)
      update = optional(string)
      delete = optional(string)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, v in var.records : (
        (try(v.health_check_id, null) == null) || (try(v.health_check_key, null) == null)
      )
    ])
    error_message = "Each records entry can set only one of health_check_id or health_check_key."
  }

  validation {
    condition = alltrue([
      for k, v in var.records : (
        try(v.health_check_key, null) == null ? true : contains(keys(var.health_checks), try(v.health_check_key, ""))
      )
    ])
    error_message = "When records[*].health_check_key is set, it must match a key in health_checks."
  }

  validation {
    condition = alltrue([
      for k, v in var.records : (
        (try(v.health_check_id, null) == null && try(v.health_check_key, null) == null) || (
          try(v.weighted_routing_policy, null) != null ||
          try(v.failover_routing_policy, null) != null ||
          try(v.geolocation_routing_policy, null) != null ||
          try(v.geoproximity_routing_policy, null) != null ||
          try(v.latency_routing_policy, null) != null ||
          try(v.cidr_routing_policy, null) != null ||
          coalesce(try(v.multivalue_answer_routing_policy, null), false)
        )
      )
    ])
    error_message = "When a record sets health_check_id or health_check_key, it must also set a routing policy (weighted, failover, geolocation, geoproximity, latency, cidr, or multivalue_answer_routing_policy=true)."
  }
}
