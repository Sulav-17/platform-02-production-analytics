param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Command,

    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$TerraformArgs
)

$ErrorActionPreference = "Stop"

$env:AWS_PROFILE = "terraform-admin"
$env:AWS_REGION = "ca-central-1"
$env:AWS_DEFAULT_REGION = "ca-central-1"

$account = aws sts get-caller-identity `
    --profile $env:AWS_PROFILE `
    --query Account `
    --output text

if ($LASTEXITCODE -ne 0) {
    throw "AWS authentication failed. Run 'aws login' and try again."
}

if ($account -ne "611932493728") {
    throw "Wrong AWS account: $account"
}

$arn = aws sts get-caller-identity `
    --profile $env:AWS_PROFILE `
    --query Arn `
    --output text

if ($arn -match "project1-s3-cli") {
    throw "Refusing to run Terraform with project1-s3-cli."
}

$repoRoot = Split-Path -Parent $PSScriptRoot
$terraformDir = Join-Path $repoRoot "infra\terraform"

if (-not (Test-Path $terraformDir)) {
    throw "Terraform directory not found: $terraformDir"
}

Write-Host ""
Write-Host "Terraform AWS identity: $arn"
Write-Host "AWS region: $env:AWS_REGION"
Write-Host ""

& terraform "-chdir=$terraformDir" $Command @TerraformArgs

exit $LASTEXITCODE
