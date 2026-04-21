# complete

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
| <a name="module_zone_vpc"></a> [zone\_vpc](#module\_zone\_vpc) | terraform.registry.launch.nttdata.com/module_primitive/vpc/aws | ~> 1.0 |
| <a name="module_association_vpc"></a> [association\_vpc](#module\_association\_vpc) | terraform.registry.launch.nttdata.com/module_primitive/vpc/aws | ~> 1.0 |
| <a name="module_authorized_vpc"></a> [authorized\_vpc](#module\_authorized\_vpc) | terraform.registry.launch.nttdata.com/module_primitive/vpc/aws | ~> 1.0 |
| <a name="module_route53_private_hosted_zone"></a> [route53\_private\_hosted\_zone](#module\_route53\_private\_hosted\_zone) | ../.. | n/a |

## Resources

| Name | Type |
|------|------|
| [aws_default_security_group.association_vpc](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/default_security_group) | resource |
| [aws_default_security_group.authorized_vpc](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/default_security_group) | resource |
| [aws_default_security_group.zone_vpc](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/default_security_group) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_logical_product_family"></a> [logical\_product\_family](#input\_logical\_product\_family) | Name of the product family for resource naming. | `string` | `"launch"` | no |
| <a name="input_logical_product_service"></a> [logical\_product\_service](#input\_logical\_product\_service) | Name of the product service for resource naming. | `string` | `"dns"` | no |
| <a name="input_class_env"></a> [class\_env](#input\_class\_env) | Environment class for resource naming. | `string` | `"test"` | no |
| <a name="input_instance_env"></a> [instance\_env](#input\_instance\_env) | Environment instance number for resource naming. | `number` | `0` | no |
| <a name="input_instance_resource"></a> [instance\_resource](#input\_instance\_resource) | Resource instance number for resource naming. | `number` | `0` | no |
| <a name="input_resource_names_map"></a> [resource\_names\_map](#input\_resource\_names\_map) | Map consumed by the resource naming module. | <pre>map(object({<br/>    name       = string<br/>    max_length = optional(number, 60)<br/>  }))</pre> | <pre>{<br/>  "health_check": {<br/>    "max_length": 64,<br/>    "name": "r53hc"<br/>  },<br/>  "hosted_zone": {<br/>    "max_length": 63,<br/>    "name": "r53z"<br/>  },<br/>  "record": {<br/>    "max_length": 63,<br/>    "name": "r53rec"<br/>  }<br/>}</pre> | no |
| <a name="input_zone_name"></a> [zone\_name](#input\_zone\_name) | Optional explicit hosted zone name. | `string` | `null` | no |
| <a name="input_zone_domain"></a> [zone\_domain](#input\_zone\_domain) | Domain suffix used by generated zone names. | `string` | `"internal"` | no |
| <a name="input_zone_comment"></a> [zone\_comment](#input\_zone\_comment) | Hosted zone comment. | `string` | `"Managed by terraform reference module"` | no |
| <a name="input_zone_vpc_cidr_block"></a> [zone\_vpc\_cidr\_block](#input\_zone\_vpc\_cidr\_block) | CIDR block for the VPC associated during hosted zone creation. | `string` | `"10.20.0.0/16"` | no |
| <a name="input_association_vpc_cidr_block"></a> [association\_vpc\_cidr\_block](#input\_association\_vpc\_cidr\_block) | CIDR block for the VPC associated via route53\_zone\_association. | `string` | `"10.21.0.0/16"` | no |
| <a name="input_authorized_vpc_cidr_block"></a> [authorized\_vpc\_cidr\_block](#input\_authorized\_vpc\_cidr\_block) | CIDR block for the VPC authorized via route53\_vpc\_association\_authorization. | `string` | `"10.22.0.0/16"` | no |
| <a name="input_zone_vpc_region"></a> [zone\_vpc\_region](#input\_zone\_vpc\_region) | Optional region for the initial zone VPC association. | `string` | `null` | no |
| <a name="input_association_vpc_region"></a> [association\_vpc\_region](#input\_association\_vpc\_region) | Optional region for additional zone association. | `string` | `null` | no |
| <a name="input_authorized_vpc_region"></a> [authorized\_vpc\_region](#input\_authorized\_vpc\_region) | Optional region for association authorization. | `string` | `null` | no |
| <a name="input_zone_force_destroy"></a> [zone\_force\_destroy](#input\_zone\_force\_destroy) | Whether to force hosted zone deletion by removing all records first. | `bool` | `true` | no |
| <a name="input_health_check_type"></a> [health\_check\_type](#input\_health\_check\_type) | Route53 health check type. | `string` | `"HTTPS"` | no |
| <a name="input_health_check_fqdn"></a> [health\_check\_fqdn](#input\_health\_check\_fqdn) | Route53 health check target FQDN. | `string` | `"example.com"` | no |
| <a name="input_health_check_port"></a> [health\_check\_port](#input\_health\_check\_port) | Route53 health check target port. | `number` | `443` | no |
| <a name="input_health_check_resource_path"></a> [health\_check\_resource\_path](#input\_health\_check\_resource\_path) | Route53 health check HTTP path. | `string` | `"/"` | no |
| <a name="input_record_name"></a> [record\_name](#input\_record\_name) | Record name created in the private hosted zone. | `string` | `"app"` | no |
| <a name="input_record_type"></a> [record\_type](#input\_record\_type) | Record type created in the private hosted zone. | `string` | `"A"` | no |
| <a name="input_record_value"></a> [record\_value](#input\_record\_value) | Record value for the A record. | `string` | `"10.21.1.10"` | no |
| <a name="input_secondary_record_value"></a> [secondary\_record\_value](#input\_secondary\_record\_value) | Record value for the SECONDARY failover A record. | `string` | `"10.21.1.11"` | no |
| <a name="input_record_ttl"></a> [record\_ttl](#input\_record\_ttl) | TTL in seconds for the route53 record. | `number` | `60` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to all taggable resources in this example. | `map(string)` | <pre>{<br/>  "Environment": "test",<br/>  "Owner": "terratest"<br/>}</pre> | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_zone_id"></a> [zone\_id](#output\_zone\_id) | Hosted zone ID managed by the module. |
| <a name="output_zone_name"></a> [zone\_name](#output\_zone\_name) | Hosted zone name managed by the module. |
| <a name="output_zone_arn"></a> [zone\_arn](#output\_zone\_arn) | Hosted zone ARN managed by the module. |
| <a name="output_zone_vpc_id"></a> [zone\_vpc\_id](#output\_zone\_vpc\_id) | Zone owner VPC ID. |
| <a name="output_association_vpc_id"></a> [association\_vpc\_id](#output\_association\_vpc\_id) | Additional associated VPC ID. |
| <a name="output_authorized_vpc_id"></a> [authorized\_vpc\_id](#output\_authorized\_vpc\_id) | Authorized VPC ID for cross-account association workflow. |
| <a name="output_associated_vpc_ids"></a> [associated\_vpc\_ids](#output\_associated\_vpc\_ids) | VPCs associated with the hosted zone (owner + same-account associations). |
| <a name="output_association_authorization_id"></a> [association\_authorization\_id](#output\_association\_authorization\_id) | Route53 association authorization ID. |
| <a name="output_health_check_id"></a> [health\_check\_id](#output\_health\_check\_id) | Route53 health check ID created by the module. |
| <a name="output_health_check_arn"></a> [health\_check\_arn](#output\_health\_check\_arn) | Route53 health check ARN created by the module. |
| <a name="output_record_id"></a> [record\_id](#output\_record\_id) | Route53 record ID created by the module. |
| <a name="output_record_fqdn"></a> [record\_fqdn](#output\_record\_fqdn) | Route53 record FQDN created by the module. |
| <a name="output_record_name"></a> [record\_name](#output\_record\_name) | Expected record name from test input. |
| <a name="output_record_type"></a> [record\_type](#output\_record\_type) | Expected record type from test input. |
| <a name="output_record_value"></a> [record\_value](#output\_record\_value) | Expected PRIMARY record value from test input. |
| <a name="output_record_ttl"></a> [record\_ttl](#output\_record\_ttl) | Expected record TTL from test input. |
| <a name="output_health_check_type"></a> [health\_check\_type](#output\_health\_check\_type) | Expected health check type from test input. |
| <a name="output_health_check_fqdn"></a> [health\_check\_fqdn](#output\_health\_check\_fqdn) | Expected health check FQDN from test input. |
<!-- END_TF_DOCS -->
