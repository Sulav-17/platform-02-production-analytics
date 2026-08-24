# Redshift Serverless Production Architecture

## Overview

Project 2 extends the Project 1 batch pipeline into a production-style analytics platform.

Final analytics flow:

IESO + ECCC
→ Airflow
→ Local PostgreSQL
→ S3 staging
→ Redshift Serverless landing tables
→ dbt transformations
→ analytics marts
→ Soda quality checks

## AWS Infrastructure

Region: ca-central-1

Redshift Serverless:
- Namespace: platform-02-analytics
- Workgroup: platform-02-analytics
- Database: ontario_energy
- Base capacity: 4 RPU
- Maximum capacity: 4 RPU
- Daily compute guardrail: 4 RPU-hours
- Breach action: deactivate

Terraform manages:
- Redshift Serverless
- networking/security group
- staging S3 bucket
- IAM users and roles
- usage guardrail

## IAM and Security Boundaries

terraform-admin
- infrastructure administration only
- never used by the automated data pipeline

platform-02-airflow-runtime
- Airflow runtime identity
- S3 staging access
- Redshift Data API access
- landing-table permissions
- owns dbt analytics schemas
- COPY-specific ASSUMEROLE permission

platform-02-redshift-s3-copy
- assumed by Redshift
- read-only access to staging S3 files

soda_reader
- Redshift database user
- USAGE only on analytics_marts
- SELECT on current and future tables in analytics_marts
- password stored locally in gitignored .env.airflow

## PostgreSQL to Redshift Sync

The pipeline uses:

PostgreSQL
→ CSV export
→ S3 postgres-snapshot/<timestamp>/
→ COPY NOLOAD validation
→ transactional DELETE + COPY
→ Redshift

COPY settings:
- CSV
- IGNOREHEADER 1
- EMPTYASNULL
- DATEFORMAT 'auto'
- TIMEFORMAT 'auto'

TRUNCATE is intentionally not used because Redshift TRUNCATE commits immediately and would weaken rollback guarantees.

## S3 Staging

Bucket:
platform-02-redshift-stage-611932493728

Properties:
- private
- encrypted
- public access blocked
- staging files expire after 7 days

This bucket is temporary warehouse staging.

The Project 1 raw-data S3 bucket remains the permanent raw-data store.

## dbt Portability

The same dbt project runs against both PostgreSQL and Redshift.

Verified:
- PostgreSQL: 69/69 PASS
- Redshift: 69/69 PASS

Compatibility macros:
- portable_dateadd
- portable_duration_seconds

These avoid database-specific SQL differences involving:
- make_interval
- generate_series
- timestamp subtraction
- datediff/dateadd behaviour
- TIMESTAMPTZ casting

Redshift dbt models run under:
IAM:platform-02-airflow-runtime

## Soda on Redshift

Soda validates:
- energy demand
- weather
- pipeline health
- freshness

Freshness threshold:
36 hours

soda-redshift v4.21.1 does not support the Redshift Serverless IAM credential flow used by dbt.

For that reason, Soda uses the dedicated read-only database user:
soda_reader

This is an intentional compatibility workaround rather than expanding the Airflow runtime IAM permissions.

## Airflow Production Flow

store_ieso + store_weather
→ redshift_sync
→ dbt_build_redshift
→ soda_redshift

The entire DAG has been verified successfully end to end.

## Failure and Recovery

Controlled failure/recovery testing was completed.

The pipeline correctly:
- surfaced the failure
- applied Airflow retry behaviour
- prevented downstream success while upstream work failed
- recovered after the failure condition was restored
- completed successfully on rerun

## Important Implementation Gotchas

### Docker image rebuilds

dbt/, soda/, and src/ are copied into Dockerfile.airflow.

Changes to these directories require:

docker compose ... up -d --build

--force-recreate alone can reuse a stale image.

The Airflow DAG directory is volume-mounted and does not require an image rebuild for DAG-only changes.

### PowerShell JSON BOM

Windows PowerShell:

ConvertTo-Json | Set-Content -Encoding utf8

can write a UTF-8 BOM.

AWS CLI --cli-input-json rejected these files.

BOM-free JSON was written with System.IO.File.WriteAllText and UTF8Encoding(false).

### PowerShell SQL quoting

Complex quoted SQL should not be passed through AWS CLI PowerShell argument arrays.

Use:

--cli-input-json file://...

instead.

### Redshift COPY role

Granting ASSUMEROLE on the role ARN does not automatically authorize:

IAM_ROLE default

The runtime identity therefore also requires:

GRANT ASSUMEROLE ON DEFAULT
TO "IAM:platform-02-airflow-runtime"
FOR COPY;

## Current Limitations

### Local PostgreSQL dependency

Airflow currently depends on PostgreSQL running locally through Docker.

This is intentional for the portfolio project to control AWS costs.

A larger production environment would use a managed landing database or remove this intermediate dependency.

### Public Redshift access

The Redshift workgroup is publicly accessible with a developer /32 security-group rule so locally hosted Airflow/dbt/Soda can reach it.

This is development-only.

A production deployment would use private networking and run Airflow inside AWS.

### Soda credentials

soda_reader uses a database password because the installed Soda Redshift connector does not support the required Redshift Serverless IAM authentication flow.

A deployed production system would store this secret in AWS Secrets Manager or another managed secret store.

## Cost Controls

Redshift Serverless:
- Base: 4 RPU
- Max: 4 RPU
- Daily usage limit: 4 RPU-hours
- Automatic deactivation on limit breach

Temporary S3 staging expires after 7 days.

Expensive AWS infrastructure should not remain running indefinitely for this portfolio project.

## Destroy and Recreate

Terraform infrastructure can be reviewed with:

.\scripts\tf.ps1 plan

and created with:

.\scripts\tf.ps1 apply

When the cloud environment is no longer required, Terraform-managed billable infrastructure can be destroyed and recreated later.

Permanent assets such as raw S3 data must be reviewed before any destroy operation.

Local PostgreSQL remains the clean operational landing layer.
