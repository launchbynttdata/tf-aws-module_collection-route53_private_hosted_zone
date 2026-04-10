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
  default     = "route53"
}

variable "class_env" {
  description = "Environment class for resource naming."
  type        = string
  default     = "test"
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

variable "zone_name" {
  description = "Optional explicit hosted zone name."
  type        = string
  default     = null
}

variable "zone_domain" {
  description = "Domain suffix used by generated zone names."
  type        = string
  default     = "internal"
}

variable "zone_comment" {
  description = "Hosted zone comment."
  type        = string
  default     = "Managed by terraform reference module"
}

variable "zone_vpc_cidr_block" {
  description = "CIDR block for the VPC associated during hosted zone creation."
  type        = string
  default     = "10.20.0.0/16"
}

variable "association_vpc_cidr_block" {
  description = "CIDR block for the VPC associated via route53_zone_association."
  type        = string
  default     = "10.21.0.0/16"
}

variable "authorized_vpc_cidr_block" {
  description = "CIDR block for the VPC authorized via route53_vpc_association_authorization."
  type        = string
  default     = "10.22.0.0/16"
}

variable "zone_vpc_region" {
  description = "Optional region for the initial zone VPC association."
  type        = string
  default     = null
}

variable "association_vpc_region" {
  description = "Optional region for additional zone association."
  type        = string
  default     = null
}

variable "authorized_vpc_region" {
  description = "Optional region for association authorization."
  type        = string
  default     = null
}

variable "zone_force_destroy" {
  description = "Whether to force hosted zone deletion by removing all records first."
  type        = bool
  default     = true
}

variable "health_check_type" {
  description = "Route53 health check type."
  type        = string
  default     = "HTTPS"
}

variable "health_check_fqdn" {
  description = "Route53 health check target FQDN."
  type        = string
  default     = "example.com"
}

variable "health_check_port" {
  description = "Route53 health check target port."
  type        = number
  default     = 443
}

variable "health_check_resource_path" {
  description = "Route53 health check HTTP path."
  type        = string
  default     = "/"
}

variable "record_name" {
  description = "Record name created in the private hosted zone."
  type        = string
  default     = "app"
}

variable "record_type" {
  description = "Record type created in the private hosted zone."
  type        = string
  default     = "A"
}

variable "record_value" {
  description = "Record value for the A record."
  type        = string
  default     = "10.21.1.10"
}

variable "secondary_record_value" {
  description = "Record value for the SECONDARY failover A record."
  type        = string
  default     = "10.21.1.11"
}

variable "record_ttl" {
  description = "TTL in seconds for the route53 record."
  type        = number
  default     = 60
}

variable "tags" {
  description = "Tags applied to all taggable resources in this example."
  type        = map(string)
  default = {
    Environment = "test"
    Owner       = "terratest"
  }
}
