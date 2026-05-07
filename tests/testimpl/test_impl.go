package testimpl

import (
  "context"
  "encoding/json"
  "fmt"
  "strconv"
  "strings"
  "testing"
  "time"

  "github.com/aws/aws-sdk-go-v2/aws"
  "github.com/aws/aws-sdk-go-v2/config"
  "github.com/aws/aws-sdk-go-v2/service/route53"
  route53types "github.com/aws/aws-sdk-go-v2/service/route53/types"
  "github.com/gruntwork-io/terratest/modules/terraform"
  "github.com/launchbynttdata/lcaf-component-terratest/types"
  "github.com/stretchr/testify/assert"
  "github.com/stretchr/testify/require"
)

type deploymentOutputs struct {
  zoneID                     string
  zoneName                   string
  zoneARN                    string
  zoneVPCID                  string
  associationVPCID           string
  authorizedVPCID            string
  associatedVPCIDs           []string
  associationAuthorizationID string
  healthCheckID              string
  healthCheckARN             string
  healthCheckType            string
  healthCheckFQDN            string
  recordID                   string
  recordFQDN                 string
  recordName                 string
  recordType                 string
  recordValue                string
  recordTTL                  int64
}

func TestComposableComplete(t *testing.T, ctx types.TestContext) {
  outputs := readOutputs(t, ctx)
  client := route53Client(t)

  verifyOutputsContract(t, outputs)
  verifyRoute53State(t, client, outputs)

  t.Run("WriteOperationUpsertAndDeleteTXTRecord", func(t *testing.T) {
    writeAndDeleteTXTRecord(t, client, outputs)
  })
}

func TestComposableCompleteReadOnly(t *testing.T, ctx types.TestContext) {
  outputs := readOutputs(t, ctx)
  client := route53Client(t)

  verifyOutputsContract(t, outputs)
  verifyRoute53State(t, client, outputs)
}

func readOutputs(t *testing.T, ctx types.TestContext) deploymentOutputs {
  t.Helper()

  opts := ctx.TerratestTerraformOptions()
  ttlString := terraform.Output(t, opts, "record_ttl")
  ttl, err := strconv.ParseInt(ttlString, 10, 64)
  require.NoError(t, err, "record_ttl output must be parseable as int64")

  associatedVPCIDsJSON := terraform.OutputJson(t, opts, "associated_vpc_ids")
  var associatedVPCIDs []string
  require.NoError(t, json.Unmarshal([]byte(associatedVPCIDsJSON), &associatedVPCIDs), "associated_vpc_ids output must be a JSON list of strings")

  return deploymentOutputs{
    zoneID:                     terraform.Output(t, opts, "zone_id"),
    zoneName:                   terraform.Output(t, opts, "zone_name"),
    zoneARN:                    terraform.Output(t, opts, "zone_arn"),
    zoneVPCID:                  terraform.Output(t, opts, "zone_vpc_id"),
    associationVPCID:           terraform.Output(t, opts, "association_vpc_id"),
    authorizedVPCID:            terraform.Output(t, opts, "authorized_vpc_id"),
    associatedVPCIDs:           associatedVPCIDs,
    associationAuthorizationID: terraform.Output(t, opts, "association_authorization_id"),
    healthCheckID:              terraform.Output(t, opts, "health_check_id"),
    healthCheckARN:             terraform.Output(t, opts, "health_check_arn"),
    healthCheckType:            terraform.Output(t, opts, "health_check_type"),
    healthCheckFQDN:            terraform.Output(t, opts, "health_check_fqdn"),
    recordID:                   terraform.Output(t, opts, "record_id"),
    recordFQDN:                 terraform.Output(t, opts, "record_fqdn"),
    recordName:                 terraform.Output(t, opts, "record_name"),
    recordType:                 terraform.Output(t, opts, "record_type"),
    recordValue:                terraform.Output(t, opts, "record_value"),
    recordTTL:                  ttl,
  }
}

func route53Client(t *testing.T) *route53.Client {
  t.Helper()

  cfg, err := config.LoadDefaultConfig(context.Background())
  require.NoError(t, err)

  return route53.NewFromConfig(cfg)
}

func verifyOutputsContract(t *testing.T, outputs deploymentOutputs) {
  t.Helper()

  assert.Regexp(t, "^Z[A-Z0-9]+$", outputs.zoneID, "zone_id should be a Route53 hosted zone ID")
  assert.Regexp(t, "^arn:aws:route53:::[^\n]+$", outputs.zoneARN, "zone_arn should be a Route53 ARN")
  assert.Regexp(t, "^vpc-[0-9a-f]+$", outputs.zoneVPCID, "zone_vpc_id should be a VPC ID")
  assert.Regexp(t, "^vpc-[0-9a-f]+$", outputs.associationVPCID, "association_vpc_id should be a VPC ID")
  assert.Regexp(t, "^vpc-[0-9a-f]+$", outputs.authorizedVPCID, "authorized_vpc_id should be a VPC ID")
  assert.NotEqual(t, outputs.zoneVPCID, outputs.associationVPCID, "association_vpc_id should be different from zone_vpc_id")
  assert.NotEqual(t, outputs.zoneVPCID, outputs.authorizedVPCID, "authorized_vpc_id should be different from zone_vpc_id")

  assert.Contains(t, outputs.associatedVPCIDs, outputs.zoneVPCID, "associated_vpc_ids should include the zone owner VPC")
  assert.Contains(t, outputs.associatedVPCIDs, outputs.associationVPCID, "associated_vpc_ids should include the additional same-account association VPC")
  assert.NotContains(t, outputs.associatedVPCIDs, outputs.authorizedVPCID, "associated_vpc_ids should not include the cross-account authorized VPC (accepter lives in the other account)")

  assert.Contains(t, outputs.associationAuthorizationID, outputs.zoneID, "association_authorization_id should include zone_id")
  assert.Contains(t, outputs.associationAuthorizationID, outputs.authorizedVPCID, "association_authorization_id should include authorized_vpc_id")

  assert.NotEmpty(t, outputs.healthCheckID)
  assert.Regexp(t, "^arn:aws:route53:::[^\n]+$", outputs.healthCheckARN, "health_check_arn should be a Route53 ARN")
  assert.NotEmpty(t, outputs.recordID)
  assert.NotEmpty(t, outputs.recordFQDN)

  expectedRecordFQDN := fmt.Sprintf("%s.%s", outputs.recordName, outputs.zoneName)
  assert.Equal(t, normalizeDNSName(expectedRecordFQDN), normalizeDNSName(outputs.recordFQDN), "record_fqdn should match record_name + zone_name")
}

func verifyRoute53State(t *testing.T, client *route53.Client, outputs deploymentOutputs) {
  t.Helper()

  zone := verifyHostedZone(t, client, outputs)
  verifyAdditionalAssociation(t, zone, outputs)
  verifyAssociationAuthorization(t, client, outputs)
  verifyHealthCheck(t, client, outputs)
  verifyRecord(t, client, outputs)
}

func verifyHostedZone(t *testing.T, client *route53.Client, outputs deploymentOutputs) *route53.GetHostedZoneOutput {
  t.Helper()

  zone, err := client.GetHostedZone(context.Background(), &route53.GetHostedZoneInput{Id: aws.String(outputs.zoneID)})
  require.NoError(t, err)
  require.NotNil(t, zone.HostedZone)

  apiZoneID := strings.TrimPrefix(aws.ToString(zone.HostedZone.Id), "/hostedzone/")
  assert.Equal(t, outputs.zoneID, apiZoneID)
	assert.True(t, zone.HostedZone.Config.PrivateZone, "zone should be private")
  assert.Equal(t, normalizeDNSName(outputs.zoneName), normalizeDNSName(aws.ToString(zone.HostedZone.Name)))

  return zone
}

func verifyAdditionalAssociation(t *testing.T, zone *route53.GetHostedZoneOutput, outputs deploymentOutputs) {
  t.Helper()

  require.NotNil(t, zone.VPCs)

  associatedVPCs := map[string]bool{}
  for _, vpc := range zone.VPCs {
    associatedVPCs[aws.ToString(vpc.VPCId)] = true
  }

  assert.True(t, associatedVPCs[outputs.zoneVPCID], "zone owner VPC should be associated")
  assert.True(t, associatedVPCs[outputs.associationVPCID], "additional association VPC should be associated")
}

func verifyAssociationAuthorization(t *testing.T, client *route53.Client, outputs deploymentOutputs) {
  t.Helper()

  authorizations, err := client.ListVPCAssociationAuthorizations(
    context.Background(),
    &route53.ListVPCAssociationAuthorizationsInput{HostedZoneId: aws.String(outputs.zoneID)},
  )
  require.NoError(t, err)

  found := false
  for _, vpc := range authorizations.VPCs {
    if aws.ToString(vpc.VPCId) == outputs.authorizedVPCID {
      found = true
      break
    }
  }

  require.True(t, found, "expected association authorization for authorized_vpc_id")
}

func verifyHealthCheck(t *testing.T, client *route53.Client, outputs deploymentOutputs) {
  t.Helper()

  healthCheck, err := client.GetHealthCheck(context.Background(), &route53.GetHealthCheckInput{HealthCheckId: aws.String(outputs.healthCheckID)})
  require.NoError(t, err)
  require.NotNil(t, healthCheck.HealthCheck)
  require.NotNil(t, healthCheck.HealthCheck.HealthCheckConfig)

  assert.Equal(t, outputs.healthCheckType, string(healthCheck.HealthCheck.HealthCheckConfig.Type))
  assert.Equal(t, normalizeDNSName(outputs.healthCheckFQDN), normalizeDNSName(aws.ToString(healthCheck.HealthCheck.HealthCheckConfig.FullyQualifiedDomainName)))
}

func verifyRecord(t *testing.T, client *route53.Client, outputs deploymentOutputs) {
	t.Helper()

  rrSets, err := client.ListResourceRecordSets(context.Background(), &route53.ListResourceRecordSetsInput{
    HostedZoneId:    aws.String(outputs.zoneID),
    StartRecordName: aws.String(outputs.recordFQDN),
  })
  require.NoError(t, err)

  expectedFQDNWithDot := ensureTrailingDot(normalizeDNSName(outputs.recordFQDN))

	found := false
	for _, rrSet := range rrSets.ResourceRecordSets {
		if normalizeDNSName(aws.ToString(rrSet.Name)) == normalizeDNSName(expectedFQDNWithDot) &&
			string(rrSet.Type) == outputs.recordType &&
			aws.ToString(rrSet.HealthCheckId) == outputs.healthCheckID {
			found = true
			assert.Equal(t, outputs.recordTTL, aws.ToInt64(rrSet.TTL), "record TTL should match test.tfvars")
			require.NotEmpty(t, rrSet.ResourceRecords)
			assert.Equal(t, outputs.recordValue, aws.ToString(rrSet.ResourceRecords[0].Value), "record value should match test.tfvars")
			assert.Equal(t, outputs.healthCheckID, aws.ToString(rrSet.HealthCheckId), "record should reference the module-managed health check")
			assert.Equal(t, route53types.ResourceRecordSetFailoverPrimary, rrSet.Failover, "record with health check should be the PRIMARY failover record in the example")
			break
		}
	}

	require.True(t, found, "expected Route53 PRIMARY failover record %s of type %s with health check %s", outputs.recordFQDN, outputs.recordType, outputs.healthCheckID)
}

func writeAndDeleteTXTRecord(t *testing.T, client *route53.Client, outputs deploymentOutputs) {
  t.Helper()

  testRecordName := ensureTrailingDot(fmt.Sprintf("_terratest-%d.%s", time.Now().UnixNano(), outputs.zoneName))

  upsert, err := client.ChangeResourceRecordSets(context.Background(), &route53.ChangeResourceRecordSetsInput{
    HostedZoneId: aws.String(outputs.zoneID),
    ChangeBatch: &route53types.ChangeBatch{
      Changes: []route53types.Change{
        {
          Action: route53types.ChangeActionUpsert,
          ResourceRecordSet: &route53types.ResourceRecordSet{
            Name: aws.String(testRecordName),
            Type: route53types.RRTypeTxt,
            TTL:  aws.Int64(60),
            ResourceRecords: []route53types.ResourceRecord{
              {Value: aws.String("\"functional-write-test\"")},
            },
          },
        },
      },
    },
  })
  require.NoError(t, err)
  require.NotNil(t, upsert.ChangeInfo)

  waitForRoute53ChangeInSync(t, client, aws.ToString(upsert.ChangeInfo.Id))

  listAfterUpsert, err := client.ListResourceRecordSets(context.Background(), &route53.ListResourceRecordSetsInput{
    HostedZoneId:    aws.String(outputs.zoneID),
    StartRecordName: aws.String(testRecordName),
  })
  require.NoError(t, err)

  created := false
  for _, rrSet := range listAfterUpsert.ResourceRecordSets {
    if normalizeDNSName(aws.ToString(rrSet.Name)) == normalizeDNSName(testRecordName) && rrSet.Type == route53types.RRTypeTxt {
      created = true
      break
    }
  }
  require.True(t, created, "upserted TXT test record should exist")

  deleteResp, err := client.ChangeResourceRecordSets(context.Background(), &route53.ChangeResourceRecordSetsInput{
    HostedZoneId: aws.String(outputs.zoneID),
    ChangeBatch: &route53types.ChangeBatch{
      Changes: []route53types.Change{
        {
          Action: route53types.ChangeActionDelete,
          ResourceRecordSet: &route53types.ResourceRecordSet{
            Name: aws.String(testRecordName),
            Type: route53types.RRTypeTxt,
            TTL:  aws.Int64(60),
            ResourceRecords: []route53types.ResourceRecord{
              {Value: aws.String("\"functional-write-test\"")},
            },
          },
        },
      },
    },
  })
  require.NoError(t, err)
  require.NotNil(t, deleteResp.ChangeInfo)

  waitForRoute53ChangeInSync(t, client, aws.ToString(deleteResp.ChangeInfo.Id))
}

func waitForRoute53ChangeInSync(t *testing.T, client *route53.Client, changeID string) {
  t.Helper()

  deadline := time.Now().Add(5 * time.Minute)
  for time.Now().Before(deadline) {
    change, err := client.GetChange(context.Background(), &route53.GetChangeInput{Id: aws.String(changeID)})
    require.NoError(t, err)
    require.NotNil(t, change.ChangeInfo)

    if change.ChangeInfo.Status == route53types.ChangeStatusInsync {
      return
    }

    time.Sleep(2 * time.Second)
  }

  require.FailNow(t, "timed out waiting for Route53 change to become INSYNC", "change_id=%s", changeID)
}

func normalizeDNSName(name string) string {
  return strings.TrimSuffix(strings.ToLower(name), ".")
}

func ensureTrailingDot(name string) string {
  if strings.HasSuffix(name, ".") {
    return name
  }

  return name + "."
}
