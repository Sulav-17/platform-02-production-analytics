# ADR 0002: Use Redshift Serverless for Project 2 Analytics

## Status

Accepted

## Context

Project 2 needs a cloud analytical warehouse while keeping infrastructure cost and administration reasonable for a portfolio environment.

## Decision

Use Amazon Redshift Serverless as the analytical warehouse.

Local PostgreSQL remains the clean operational landing layer.

Data is synchronized using PostgreSQL → CSV → S3 → Redshift COPY.

Terraform manages the AWS infrastructure.

## Consequences

Benefits:
- realistic AWS warehouse experience
- infrastructure as code
- separation of operational and analytical workloads
- scalable dbt analytics target
- no continuously managed Redshift cluster

Trade-offs:
- Redshift Serverless still incurs usage and networking costs
- local PostgreSQL remains a development dependency
- public /32 access is required while Airflow runs locally
- some tools, notably Soda v4.21.1, have incomplete Serverless IAM support
