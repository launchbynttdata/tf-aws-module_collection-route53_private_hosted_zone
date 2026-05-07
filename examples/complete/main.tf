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

module "zone_vpc" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/vpc/aws"
  version = "~> 1.0"

  cidr_block = var.zone_vpc_cidr_block

  tags = merge(var.tags, {
    Name = "route53-zone-vpc"
  })
}

module "association_vpc" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/vpc/aws"
  version = "~> 1.0"

  cidr_block = var.association_vpc_cidr_block

  tags = merge(var.tags, {
    Name = "route53-association-vpc"
  })
}

module "authorized_vpc" {
  source  = "terraform.registry.launch.nttdata.com/module_primitive/vpc/aws"
  version = "~> 1.0"

  cidr_block = var.authorized_vpc_cidr_block

  tags = merge(var.tags, {
    Name = "route53-authorized-vpc"
  })
}

resource "aws_default_security_group" "zone_vpc" {
  vpc_id = module.zone_vpc.vpc_id

  ingress = []
  egress  = []

  tags = merge(var.tags, {
    Name = "route53-zone-vpc-default-sg"
  })
}

resource "aws_default_security_group" "association_vpc" {
  vpc_id = module.association_vpc.vpc_id

  ingress = []
  egress  = []

  tags = merge(var.tags, {
    Name = "route53-association-vpc-default-sg"
  })
}

resource "aws_default_security_group" "authorized_vpc" {
  vpc_id = module.authorized_vpc.vpc_id

  ingress = []
  egress  = []

  tags = merge(var.tags, {
    Name = "route53-authorized-vpc-default-sg"
  })
}

module "route53_private_hosted_zone" {
  source = "../.."

  logical_product_family  = var.logical_product_family
  logical_product_service = var.logical_product_service
  class_env               = var.class_env
  instance_env            = var.instance_env
  instance_resource       = var.instance_resource
  resource_names_map      = var.resource_names_map

  create_zone        = true
  zone_name          = var.zone_name
  zone_domain        = var.zone_domain
  zone_comment       = var.zone_comment
  zone_vpc_id        = module.zone_vpc.vpc_id
  zone_vpc_region    = var.zone_vpc_region
  zone_force_destroy = var.zone_force_destroy

  # Same-account associations default to cross_account_accepter = false and are attached
  # directly on the zone via the primitive's vpc_associations input.
  associations = {
    shared = {
      vpc_id     = module.association_vpc.vpc_id
      vpc_region = var.association_vpc_region
    }
  }

  association_authorizations = {
    cross_account = {
      vpc_id     = module.authorized_vpc.vpc_id
      vpc_region = var.authorized_vpc_region
    }
  }

  health_checks = {
    api = {
      type          = var.health_check_type
      fqdn          = var.health_check_fqdn
      port          = var.health_check_port
      resource_path = var.health_check_resource_path
      tags = {
        Name = "route53-api-health-check"
      }
    }
  }

  records = {
    api_primary = {
      name             = var.record_name
      type             = var.record_type
      ttl              = var.record_ttl
      records          = [var.record_value]
      set_identifier   = "primary"
      health_check_key = "api"
      failover_routing_policy = {
        type = "PRIMARY"
      }
    }
    api_secondary = {
      name           = var.record_name
      type           = var.record_type
      ttl            = var.record_ttl
      records        = [var.secondary_record_value]
      set_identifier = "secondary"
      failover_routing_policy = {
        type = "SECONDARY"
      }
    }
  }

  tags = var.tags
}
