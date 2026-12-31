
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Step {
    param([Parameter(Mandatory)][string]$Message)
    Write-Host "`n=== $Message ===" -ForegroundColor Cyan
}

function Invoke-Terraform {
    param(
        [Parameter(Mandatory)]
        [string[]]$Arguments,

        [Parameter(Mandatory)]
        [string]$WorkingDirectory
    )

    Push-Location $WorkingDirectory

    try {
        Write-Host "terraform $($Arguments -join ' ')"
        & terraform @Arguments

        if ($LASTEXITCODE -ne 0) {
            throw "Terraform failed with exit code $LASTEXITCODE."
        }
    }
    finally {
        Pop-Location
    }
}

function Test-TerraformPlanSafety {
    param(
        [Parameter(Mandatory)]
        [string]$PlanFile,

        [Parameter(Mandatory)]
        [string]$WorkingDirectory
    )

    Write-Step "Terraform Plan Safety Analysis"

    Push-Location $WorkingDirectory

    try {
        $planOutput = & terraform show -json $PlanFile
        $terraformExitCode = $LASTEXITCODE

        if ($terraformExitCode -ne 0) {
            throw "Unable to inspect Terraform plan. Exit code: $terraformExitCode."
        }

        try {
            $plan = ($planOutput -join "`n") | ConvertFrom-Json -ErrorAction Stop
        }
        catch {
            throw "Unable to parse Terraform plan JSON. Apply blocked. $($_.Exception.Message)"
        }

        if ($null -eq $plan -or $plan -isnot [System.Management.Automation.PSCustomObject]) {
            throw "Terraform plan JSON is empty. Apply blocked."
        }

        $formatVersionProperty = $plan.PSObject.Properties["format_version"]
        $erroredProperty = $plan.PSObject.Properties["errored"]
        $completeProperty = $plan.PSObject.Properties["complete"]
        $applyableProperty = $plan.PSObject.Properties["applyable"]
        if (
            $null -eq $formatVersionProperty -or
            $formatVersionProperty.Value -isnot [string] -or
            $formatVersionProperty.Value -notmatch '^\d+\.\d+$' -or
            $null -eq $erroredProperty -or $erroredProperty.Value -isnot [bool] -or
            $null -eq $completeProperty -or $completeProperty.Value -isnot [bool] -or
            $null -eq $applyableProperty -or $applyableProperty.Value -isnot [bool]
        ) {
            throw "Terraform plan is missing required metadata or has invalid metadata types. Apply blocked."
        }

        if ($plan.errored -eq $true) {
            throw "Terraform reported an errored plan. Apply blocked."
        }

        if ($plan.complete -eq $false) {
            throw "Terraform plan is incomplete. Apply blocked."
        }

        $resourceChangesProperty = $plan.PSObject.Properties["resource_changes"]
        if ($null -eq $resourceChangesProperty -or $resourceChangesProperty.Value -isnot [System.Array]) {
            throw "Terraform plan is missing resource_changes. Apply blocked."
        }

        $outputChangesProperty = $plan.PSObject.Properties["output_changes"]
        $outputChanges = $null
        if ($null -ne $outputChangesProperty) {
            $outputChanges = $outputChangesProperty.Value
        }

        if (
            $null -ne $outputChanges -and
            $outputChanges -isnot [System.Management.Automation.PSCustomObject]
        ) {
            throw "Terraform plan contains malformed output_changes. Apply blocked."
        }

        $supportedActions = @("no-op", "create", "read", "update", "delete")
        $hasActionableChanges = $false

        foreach ($change in @($plan.resource_changes)) {
            if ($null -eq $change -or $change -isnot [System.Management.Automation.PSCustomObject]) {
                throw "Terraform plan contains malformed resource_changes. Apply blocked."
            }

            $addressProperty = $change.PSObject.Properties["address"]
            if (
                $null -eq $addressProperty -or
                $addressProperty.Value -isnot [string] -or
                [string]::IsNullOrWhiteSpace($addressProperty.Value)
            ) {
                throw "Terraform plan contains malformed resource address data. Apply blocked."
            }

            $changeProperty = $change.PSObject.Properties["change"]
            if (
                $null -eq $changeProperty -or
                $null -eq $changeProperty.Value -or
                $changeProperty.Value -isnot [System.Management.Automation.PSCustomObject]
            ) {
                throw "Terraform plan contains malformed resource change data. Apply blocked."
            }

            $actionsProperty = $changeProperty.Value.PSObject.Properties["actions"]
            if (
                $null -eq $actionsProperty -or
                $actionsProperty.Value -isnot [System.Array] -or
                $actionsProperty.Value.Count -eq 0
            ) {
                throw "Terraform plan contains malformed resource actions. Apply blocked."
            }

            $actions = $actionsProperty.Value
            foreach ($action in $actions) {
                if ($action -isnot [string] -or [string]::IsNullOrWhiteSpace($action)) {
                    throw "Terraform plan contains malformed resource actions. Apply blocked."
                }

                if ($supportedActions -notcontains $action) {
                    throw "Terraform plan contains an unsupported resource action. Apply blocked."
                }
            }

            if ($actions -contains "no-op" -and $actions.Count -ne 1) {
                throw "Terraform plan contains malformed resource actions. Apply blocked."
            }

            if ($actions -contains "delete") {
                Write-Host "`nDESTRUCTIVE CHANGE DETECTED:" -ForegroundColor Red
                Write-Host "$($change.address): $($actions -join ', ')"

                throw "Apply blocked. The plan contains resource deletion or replacement."
            }

            if ($actions -notcontains "no-op") {
                $hasActionableChanges = $true
            }
        }

        if ($null -ne $outputChanges) {
            foreach ($outputChange in $outputChanges.PSObject.Properties) {
                if (
                    $null -eq $outputChange.Value -or
                    $outputChange.Value -isnot [System.Management.Automation.PSCustomObject]
                ) {
                    throw "Terraform plan contains malformed output change data. Apply blocked."
                }

                $actionsProperty = $outputChange.Value.PSObject.Properties["actions"]
                if (
                    $null -eq $actionsProperty -or
                    $actionsProperty.Value -isnot [System.Array] -or
                    $actionsProperty.Value.Count -eq 0
                ) {
                    throw "Terraform plan contains malformed output actions. Apply blocked."
                }

                $actions = $actionsProperty.Value
                foreach ($action in $actions) {
                    if ($action -isnot [string] -or [string]::IsNullOrWhiteSpace($action)) {
                        throw "Terraform plan contains malformed output actions. Apply blocked."
                    }

                    if ($supportedActions -notcontains $action) {
                        throw "Terraform plan contains an unsupported output action. Apply blocked."
                    }
                }

                if ($actions -contains "no-op" -and $actions.Count -ne 1) {
                    throw "Terraform plan contains malformed output actions. Apply blocked."
                }

                if ($actions -notcontains "no-op") {
                    $hasActionableChanges = $true
                }
            }
        }

        if ($plan.applyable -ne $true -and $hasActionableChanges) {
            throw "Terraform plan is not applyable despite containing changes. Apply blocked."
        }

        Write-Host "Plan metadata checks passed." -ForegroundColor Green

        if (-not $hasActionableChanges) {
            Write-Host "No actionable changes detected. Apply is unnecessary." -ForegroundColor Green
        }
        else {
            Write-Host "No resource deletion or replacement detected." -ForegroundColor Green
        }

        return $hasActionableChanges
    }
    finally {
        Pop-Location
    }
}


function Test-TerraformDestroyPlanSafety {
    param(
        [Parameter(Mandatory)]
        [string]$PlanFile,

        [Parameter(Mandatory)]
        [string]$WorkingDirectory,

        [Parameter(Mandatory)]
        [string]$ExpectedAddress,

        [Parameter(Mandatory)]
        [string]$TargetDescription
    )

    Write-Step "Terraform Destroy Plan Safety Analysis"

    Push-Location $WorkingDirectory

    try {
        $planOutput = & terraform show -json $PlanFile
        $terraformExitCode = $LASTEXITCODE

        if ($terraformExitCode -ne 0) {
            throw "Unable to inspect destroy plan. Exit code: $terraformExitCode."
        }

        try {
            $plan = ($planOutput -join "`n") | ConvertFrom-Json -ErrorAction Stop
        }
        catch {
            throw "Unable to parse destroy plan JSON. Destruction blocked."
        }

        if (
            $null -eq $plan -or
            $plan -isnot [System.Management.Automation.PSCustomObject]
        ) {
            throw "Invalid Terraform destroy plan. Destruction blocked."
        }

        foreach ($property in @(
            "format_version",
            "errored",
            "applyable",
            "resource_changes"
        )) {
            if ($null -eq $plan.PSObject.Properties[$property]) {
                throw "Destroy plan is missing required metadata: $property. Destruction blocked."
            }
        }

        if (
            $plan.format_version -isnot [string] -or
            $plan.format_version -notmatch '^\d+\.\d+$' -or
            $plan.errored -isnot [bool] -or
            $plan.applyable -isnot [bool] -or
            $plan.resource_changes -isnot [System.Array]
        ) {
            throw "Destroy plan contains invalid metadata. Destruction blocked."
        }

        if (
            $plan.errored -or
            -not $plan.applyable
        ) {
            throw "Destroy plan is errored or not applyable. Destruction blocked."
        }

        $changes = @($plan.resource_changes)

        if ($changes.Count -ne 1) {
            throw "Destroy plan must contain exactly one resource change. Destruction blocked."
        }

        $change = $changes[0]

        if (
            $null -eq $change -or
            $change -isnot [System.Management.Automation.PSCustomObject] -or
            $change.address -cne $ExpectedAddress
        ) {
            throw "Destroy plan targets an unexpected resource. Destruction blocked."
        }

        if (
            $null -eq $change.change -or
            $change.change -isnot [System.Management.Automation.PSCustomObject]
        ) {
            throw "Destroy plan contains malformed resource change data. Destruction blocked."
        }

        $actions = @($change.change.actions)

        if (
            $actions.Count -ne 1 -or
            $actions[0] -cne "delete"
        ) {
            throw "Destroy plan must contain only a delete action for the approved target. Destruction blocked."
        }

        Write-Host "Destroy plan metadata checks passed." -ForegroundColor Green
        Write-Host "Approved target: $ExpectedAddress" -ForegroundColor Green
        Write-Host "Target description: $TargetDescription" -ForegroundColor Green
        Write-Host "Exactly one resource deletion detected." -ForegroundColor Green

        return $true
    }
    finally {
        Pop-Location
    }
}
