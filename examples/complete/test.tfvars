logical_product_service    = "r53phz"
class_env                  = "test"
instance_env               = 1
instance_resource          = 9
zone_domain                = "corp.internal"
record_name                = "api"
record_type                = "A"
record_value               = "10.21.1.42"
secondary_record_value     = "10.21.1.43"
record_ttl                 = 120
health_check_type          = "HTTPS"
health_check_fqdn          = "example.com"
health_check_port          = 443
health_check_resource_path = "/"

# Non-default tags validate tag propagation in tests.
tags = {
  Environment = "test"
  Owner       = "terratest"
  Service     = "route53-private-hosted-zone"
}
