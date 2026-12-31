[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet("Infrastructure", "Compute")]
    [string]$Component,

    [Parameter(Mandatory)]
    [ValidatePattern("^[a-zA-Z0-9_-]+$")]
    [string]$Environment,

    [Parameter(Mandatory)]
    [ValidateSet("validate", "plan", "apply", "destroy")]
    [string]$Action
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. "$PSScriptRoot\terraform-common.ps1"

try {
    $repoRoot = Split-Path $PSScriptRoot -Parent

    if ($Component -eq "Infrastructure") {
        $terraformRoot = Join-Path $repoRoot "terraform"
        $variableFile = Join-Path $repoRoot "config\environments\$Environment\infrastructure.tfvars"

        $destroyTarget = "module.databricks_workspace.azapi_resource.databricks_workspace"
        $destroyDescription = "Azure Databricks Workspace"
    }
    else {
        $terraformRoot = Join-Path $repoRoot "terraform\compute"
        $variableFile = Join-Path $repoRoot "config\environments\$Environment\compute.tfvars"

        $destroyTarget = "module.databricks_cluster.databricks_cluster.genai_engineering_dev_classic"
        $destroyDescription = "Databricks Compute cluster"
    }

    if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) {
        throw "Terraform CLI is not available in PATH."
    }

    if (-not (Test-Path $terraformRoot -PathType Container)) {
        throw "Terraform root does not exist: $terraformRoot"
    }

    if (-not (Test-Path $variableFile -PathType Leaf)) {
        throw "Environment variable file not found: $variableFile"
    }

    if ($Action -eq "destroy") {
        $planFile = Join-Path $terraformRoot "automation-$Environment-$($Component.ToLower())-destroy.tfplan"
    }
    else {
        $planFile = Join-Path $terraformRoot "automation-$Environment-$($Component.ToLower()).tfplan"
    }

    Write-Step "Deployment Configuration"
    Write-Host "Component     : $Component"
    Write-Host "Environment   : $Environment"
    Write-Host "Action        : $Action"
    Write-Host "Terraform root: $terraformRoot"
    Write-Host "Variable file : $variableFile"

    Write-Step "Terraform Initialization"
    Invoke-Terraform -Arguments @("init", "-input=false") -WorkingDirectory $terraformRoot

    if ($Action -eq "validate") {
        Write-Step "Terraform Validation"
        Invoke-Terraform -Arguments @("validate") -WorkingDirectory $terraformRoot

        Write-Host "`nValidation completed successfully." -ForegroundColor Green
        return
    }

    Write-Step "Terraform Plan"

    $planArguments = @(
        "plan",
        "-input=false",
        "-var-file=$variableFile"
    )

    if ($Action -eq "destroy") {
        $planArguments += @(
            "-destroy",
            "-target=$destroyTarget"
        )
    }

    $planArguments += "-out=$planFile"

    Invoke-Terraform `
        -Arguments $planArguments `
        -WorkingDirectory $terraformRoot

    if ($Action -eq "plan") {
        Write-Host "`nPlan saved to: $planFile" -ForegroundColor Green
        return
    }

    # Dedicated component-specific destroy workflow.
    if ($Action -eq "destroy") {
        $isSafeDestroyPlan = Test-TerraformDestroyPlanSafety `
            -PlanFile $planFile `
            -WorkingDirectory $terraformRoot `
            -ExpectedAddress $destroyTarget `
            -TargetDescription $destroyDescription

        if (-not $isSafeDestroyPlan) {
            throw "Destroy plan safety validation failed."
        }

        Write-Step "Review Saved Destroy Plan"

        Invoke-Terraform `
            -Arguments @("show", $planFile) `
            -WorkingDirectory $terraformRoot

        Write-Host "`nWARNING: This operation will destroy the $destroyDescription." -ForegroundColor Red

        if ($Component -eq "Infrastructure") {
            Write-Host "Protected Resource Group: rg-databricks-genai" -ForegroundColor Yellow
        }
        else {
            Write-Host "The Cluster Policy is expected to remain intact." -ForegroundColor Yellow
        }

        $approval = Read-Host "Type DESTROY to explicitly authorize this operation"

        if ($approval -cne "DESTROY") {
            Write-Host "Destroy cancelled. No resources were changed." -ForegroundColor Yellow
            return
        }

        Write-Step "Terraform Destroy Apply"

        Invoke-Terraform -Arguments @(
            "apply",
            "-input=false",
            $planFile
        ) -WorkingDirectory $terraformRoot

        Write-Host "`nTerraform $Component destruction completed successfully." -ForegroundColor Green
        return
    }

    # Normal apply workflow.
    $hasActionableChanges = Test-TerraformPlanSafety `
        -PlanFile $planFile `
        -WorkingDirectory $terraformRoot

    if (-not $hasActionableChanges) {
        Write-Host "`nNo infrastructure changes required. Apply skipped." -ForegroundColor Green
        return
    }

    Write-Step "Review Saved Terraform Plan"

    Invoke-Terraform `
        -Arguments @("show", $planFile) `
        -WorkingDirectory $terraformRoot

    Write-Host "`nApplying this plan may modify or destroy infrastructure." -ForegroundColor Yellow

    $approval = Read-Host "Type APPLY to explicitly authorize this operation"

    if ($approval -cne "APPLY") {
        Write-Host "Apply cancelled. No resources were changed." -ForegroundColor Yellow
        return
    }

    Write-Step "Terraform Apply"

    Invoke-Terraform -Arguments @(
        "apply",
        "-input=false",
        $planFile
    ) -WorkingDirectory $terraformRoot

    Write-Host "`nTerraform apply completed successfully." -ForegroundColor Green
}
catch {
    Write-Host "`nAUTOMATION FAILED: $($_.Exception.Message)" -ForegroundColor Red
    throw
}