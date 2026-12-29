# Azure Databricks Terraform Automation

Infrastructure-as-code repository for provisioning Azure Databricks infrastructure and managing Databricks compute resources with Terraform.

## Overview

This repository separates Azure infrastructure lifecycle management from Databricks compute lifecycle management:

- The infrastructure root manages an Azure Resource Group and Azure Databricks Workspace.
- The compute root manages a Databricks cluster and a cluster policy.
- Reusable modules provide parameterized resource definitions.
- Development configuration is supplied through environment-specific `.tfvars` files.
- Terraform `moved` blocks preserve existing resource addresses during migration to modules.

The repository provides reusable Terraform modules and PowerShell workflows for validation, planning, and guarded apply operations. Phases 3.1–3.8 are complete; Phase 3.9 end-to-end validation and documentation are in progress. Mocked approval testing has passed; no real Terraform Apply has been executed.

## Goals and Purpose

- Replace resource-specific, hard-coded Terraform configurations with reusable modules.
- Separate Azure infrastructure management from Databricks workspace compute management.
- Parameterize deployments through environment-specific configuration.
- Preserve existing resources and Terraform state during module refactoring.
- Establish a state-safe foundation for provisioning, updates, validation, and lifecycle management.
- Improve maintainability and operational repeatability.

## Architecture

The infrastructure and compute configurations use separate Terraform state roots. The Azure Databricks Workspace is the operational dependency between them; it is not a module dependency shared across state roots.

```mermaid
flowchart TD
    SUB["Azure Subscription"]

    subgraph INF["Infrastructure Terraform Root"]
        RG["Resource Group Module"]
        WS["Databricks Workspace Module"]
        RG --> WS
    end

    SUB --> INF
    WS --> AZWS["Azure Databricks Workspace"]

    AZWS --> COMP

    subgraph COMP["Compute Terraform Root"]
        CL["Databricks Cluster Module"]
        CP["Databricks Cluster Policy Module"]
        CP -->|policy ID| CL
    end

    subgraph ENV["Environment Configuration"]
        DEV["Development"]
        INFVARS["infrastructure.tfvars.example"]
        COMPVARS["compute.tfvars.example"]
        DEV --- INFVARS
        DEV --- COMPVARS
    end

    subgraph AUTO["PowerShell Automation"]
        DEPLOY["deploy.ps1"]
        COMMON["terraform-common.ps1"]
        DEPLOY --> COMMON
    end

    ENV -. supplies variables .-> INF
    ENV -. supplies variables .-> COMP
    DEPLOY -. operates on .-> INF
    DEPLOY -. operates on .-> COMP
```

## Implementation Status

### Phase 1: Azure Infrastructure Automation

Status: Completed.

Implemented:

- Reusable Resource Group module.
- Reusable Azure Databricks Workspace module.
- AzureRM and AzAPI provider configuration.
- Parameterized resource names, region, SKU, tags, and workspace settings.
- Infrastructure Terraform root under `terraform/`.
- `moved` blocks for Resource Group and Workspace state-address migration.

### Phase 2: Databricks Compute Automation

Status: Completed.

Implemented:

- Reusable Databricks Cluster module.
- Reusable Databricks Cluster Policy module for `Personal Compute`.
- Independent Compute Terraform root under `terraform/compute/`.
- Parameterized runtime, node, security, Spark, tagging, and Azure availability settings.
- `prevent_destroy` lifecycle protection on the cluster policy.
- The policy module output supplies its policy ID to the Databricks Cluster module.
- `moved` blocks preserve the existing Cluster and Cluster Policy resource identities during module migration.

### Phase 3: Modularization and Automation

Phases 3.1–3.8 are completed. Phase 3.9 is in progress.

Implemented:

- Reusable modules for Resource Group, Workspace, Cluster, and Cluster Policy resources.
- Development infrastructure and compute configuration files.
- Sanitized `.tfvars.example` templates.
- Separate infrastructure and compute roots.
- Pinned provider versions and committed provider lock files.
- Git exclusions for Terraform state, plans, local configuration, and generated artifacts.
- State-safe resource migration using `moved` blocks.
- PowerShell automation for component-specific validation, planning, and guarded apply operations.
- Plan inspection and safety checks, including no-op apply skipping.

`scripts/deploy.ps1` selects the Terraform root and matching environment variable file for each component. Infrastructure and Compute are always planned and applied independently.

### Phase 3.7: PowerShell Automation

Completed:

- Shared PowerShell helpers in `scripts/terraform-common.ps1`.
- Component and environment selection, Terraform availability/path checks, initialization, validation, and saved-plan generation in `scripts/deploy.ps1`.
- Saved-plan JSON inspection from the relevant Terraform root.
- Safety checks that block deletions and replacements, reject unsafe plan metadata, and fail closed when inspection or validation fails.
- No-op detection that skips apply without treating `applyable = false` as an error when there are no actionable resource changes.
- Explicit `APPLY` confirmation before applying an actionable, applyable, non-destructive saved plan.
- Existing mocked safety tests and the mocked actionable-plan approval workflow passed. The approval test intercepted Terraform apply; it did not modify infrastructure.

### Phase 3.8: Safety-Control Assessment

Completed: the safety-control assessment is complete.

### Phase 3.9: End-to-End Validation and Documentation

In progress:

- Both Terraform roots initialized using their existing provider lock files.
- Infrastructure and Compute validation and plans passed; both plans reported no changes.
- Infrastructure and Compute no-op Apply workflows passed and skipped Apply automatically.
- End-to-end validation and comprehensive operational documentation remain in progress. No real Terraform Apply has been executed.

## Repository Structure

```text
azure-databricks-automation/
├── config/
│   └── environments/
│       └── development/
│           ├── infrastructure.tfvars              # local, Git-ignored
│           ├── infrastructure.tfvars.example
│           ├── compute.tfvars                     # local, Git-ignored
│           └── compute.tfvars.example
├── modules/
│   ├── resource-group/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── databricks-workspace/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   └── providers.tf
│   ├── databricks-cluster/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   └── providers.tf
│   └── databricks-cluster-policy/
│       ├── main.tf
│       ├── variables.tf
│       ├── outputs.tf
│       └── providers.tf
├── scripts/
│   ├── terraform-common.ps1
│   └── deploy.ps1
├── terraform/
│   ├── main.tf
│   ├── variables.tf
│   ├── providers.tf
│   ├── outputs.tf
│   ├── .terraform.lock.hcl
│   └── compute/
│       ├── main.tf
│       ├── variables.tf
│       ├── providers.tf
│       └── .terraform.lock.hcl
├── .gitignore
└── README.md
```

- `config/environments/` contains environment-specific variable inputs and sanitized templates.
- `modules/resource-group/` creates the Azure Resource Group.
- `modules/databricks-workspace/` creates the Azure Databricks Workspace through the AzAPI resource type.
- `modules/databricks-cluster/` creates the parameterized Databricks cluster.
- `modules/databricks-cluster-policy/` creates the Personal Compute cluster policy and exposes its ID.
- `terraform/` is the infrastructure Terraform root.
- `terraform/compute/` is the compute Terraform root.
- `scripts/terraform-common.ps1` defines `Write-Step`, `Invoke-Terraform`, and `Test-TerraformPlanSafety`.
- `scripts/deploy.ps1` runs the selected component and environment workflow.
- Create local `.tfvars` files from the corresponding examples; these files are intentionally excluded from Git.

## Technology Stack

| Technology | Version |
|---|---|
| Terraform CLI | 1.17.3 in the verified development environment |
| AzureRM provider | 5.16.0 |
| AzAPI provider | 2.9.0 |
| Databricks provider | 1.149.0 |
| Platform | Microsoft Azure |
| Automation shell | PowerShell 5.1 |

The Terraform configuration declares a minimum CLI version of `>= 1.5.0`. This is not the verified development CLI version; use Terraform 1.17.3 or a compatible release.

## Terraform State Management

The repository uses two independent state roots:

| Root | Managed resources |
|---|---|
| `terraform/` | Azure Resource Group and Azure Databricks Workspace |
| `terraform/compute/` | Databricks cluster and cluster policy |

Independent roots isolate infrastructure and compute operations and allow each lifecycle to be planned and applied separately. State files must not be merged or copied between roots.

Terraform `moved` blocks preserve resource identity when existing resource addresses move into reusable modules. Do not edit state files manually.

After the Compute module migration, the preserved resource addresses are:

```text
module.databricks_cluster_policy.databricks_cluster_policy.personal_compute
module.databricks_cluster.databricks_cluster.genai_engineering_dev_classic
```

Neither Terraform state nor state backup files should be committed to Git.

## Configuration and Authentication

Environment settings are supplied with `.tfvars` files. Sanitized `.tfvars.example` files document the expected variable names without deployment-specific values.

- Actual `.tfvars` and `.tfvars.json` files are excluded from Git.
- Create each local environment `.tfvars` file from its corresponding example.
- Provider versions are pinned in the Terraform root configurations.
- Provider lock files are committed for dependency reproducibility.
- AzureRM authentication must use credentials supplied through a supported local Azure authentication mechanism. No credential values are stored in this repository.
- The Compute root requires a Databricks workspace host and Databricks CLI authentication profile, supplied through `terraform/compute/variables.tf`.
- Secrets, access tokens, passwords, and private keys must remain outside source control.

Use the example files as templates:

- `config/environments/development/infrastructure.tfvars.example`
- `config/environments/development/compute.tfvars.example`

Create the corresponding local `.tfvars` files only after replacing placeholders with organization-approved values.

## Prerequisites

- Terraform CLI 1.17.3 or a compatible supported release.
- An Azure subscription and permissions to manage the target Resource Group and Databricks Workspace.
- A supported local Azure authentication method for the AzureRM provider.
- Access to the target Azure Databricks Workspace.
- A configured Databricks CLI authentication profile for the Compute root.
- PowerShell 5.1 is required to run the repository automation scripts.

Before running commands, confirm that the selected Azure subscription and Databricks profile are appropriate for the target environment.

## Usage

Run these commands from the repository root. Infrastructure and Compute operations are invoked independently.

### Validate

```powershell
.\scripts\deploy.ps1 -Component Infrastructure -Environment development -Action validate
.\scripts\deploy.ps1 -Component Compute -Environment development -Action validate
```

Each action initializes the selected Terraform root before validation.

### Plan

```powershell
.\scripts\deploy.ps1 -Component Infrastructure -Environment development -Action plan
.\scripts\deploy.ps1 -Component Compute -Environment development -Action plan
```

The script selects the matching Terraform root and environment `.tfvars` file and saves a component-specific plan in that root. The `plan` action does not apply changes.

### Apply

```powershell
.\scripts\deploy.ps1 -Component Infrastructure -Environment development -Action apply
.\scripts\deploy.ps1 -Component Compute -Environment development -Action apply
```

The `apply` action creates and inspects a saved plan in the selected root, blocks unsafe changes, skips apply when there are no actionable changes, and displays an actionable plan for review. Applying proceeds only after the exact `APPLY` confirmation. The two roots are never applied as a combined operation.

## Plan Safety and Approval

Before apply, `Test-TerraformPlanSafety` runs `terraform show -json` from the selected Terraform root and validates the plan JSON:

- Requires a valid `format_version`, Boolean `errored`, `complete`, and `applyable` metadata, a `resource_changes` array, and well-formed actions. It blocks `errored = true` and `complete = false`.
- Handles missing or null `output_changes` as no output changes; a non-null value must be an output-change object with well-formed action arrays.
- Treats any resource action other than `no-op` as actionable and blocks resource actions containing `delete`, including replacements in either action order.
- Treats output actions other than `no-op` as actionable, but never interprets output changes as resource deletions or replacements.
- Requires `applyable = true` when resource or output changes are actionable. A genuine no-op is accepted even when `applyable = false`.
- Fails closed if `terraform show` fails, JSON parsing fails, required data is missing or malformed, or plan metadata is invalid.
- Skips apply for no-op plans; for actionable, applyable, non-destructive plans, displays the exact saved plan and requires explicit `APPLY` confirmation before applying it.

Mocked tests cover output-only changes and verify they are not misclassified as no-op. A separate mocked approval test confirmed that an approved actionable plan reaches the intercepted terraform apply command exactly once. No real infrastructure apply was performed.

## Validation and Testing Results

The following outcomes were observed during this validation:

| Check | Outcome |
|---|---|
| PowerShell parser validation (`terraform-common.ps1`, `deploy.ps1`) | PASS |
| Infrastructure and Compute `terraform init` using existing provider lock files | PASS |
| Infrastructure `terraform validate` | PASS |
| Compute `terraform validate` | PASS |
| Infrastructure Terraform plan | PASS; no changes |
| Compute Terraform plan | PASS; no changes |
| Infrastructure no-op Apply workflow | PASS; Apply automatically skipped |
| Compute no-op Apply workflow | PASS; Apply automatically skipped |
| Mock no-op with null or missing `output_changes` | PASS; no-op returned |
| Mock resource update | PASS; actionable returned |
| Mock output-only update | PASS; actionable returned |
| Mock output deletion | PASS; actionable, not blocked as resource destruction |
| Mock resource deletion and replacement in either action order | PASS; blocked |
| Mock `errored = true` and `complete = false` | PASS; blocked |
| Mock `applyable = false` with resource or output changes | PASS; blocked |
| Mock `applyable = false` with genuine no-op | PASS; no-op returned |
| Mock missing `resource_changes`, missing metadata, malformed JSON, and malformed `output_changes` | PASS; blocked |
| Mock resource/output action arrays mixing `no-op` with another action | PASS; blocked as malformed |
| Mock `terraform show` failure | PASS; blocked |
| Mocked actionable-plan approval workflow | PASS; intercepted apply command invoked as expected |
| Existing Infrastructure and Compute saved-plan inspection | PASS; both classified as no-op |
| Fresh Compute plan generation and inspection | PASS; no actionable changes |
| Fresh Infrastructure plan generation | PASS; no changes |

No real Terraform Apply was executed, so no Azure or Databricks resources were modified. The mocked approval workflow does not verify a real actionable Apply.

## Git and Security Practices

The repository excludes:

- Local `.tfvars` and `.tfvars.json` files.
- Terraform state and backup files.
- Terraform plans and plan files.
- `.terraform/` directories.
- Generated provider schema files.
- Private key and PEM files.

Provider lock files are retained and should be committed.

Before sharing or committing changes:

- Replace deployment values with placeholders in example files.
- Do not add state, plans, credentials, workspace URLs, resource IDs, or authentication profiles.
- Do not add personal, organizational, network, or subscription identifiers.

## Operational Safety

- Review every Terraform plan before apply.
- Never run destructive operations without explicit authorization.
- Preserve the two independent Terraform state roots.
- Do not manually edit Terraform state files.
- Use appropriate lifecycle protection for resources that must not be destroyed.
- Do not manage Azure Databricks-managed resources outside this repository unless that is explicitly intended.
- Keep local configuration and credentials outside source control.
- Treat cluster policy destruction as protected because `prevent_destroy` is enabled for the Personal Compute policy.

## Current Limitations

- Real actionable Terraform Apply execution has not been tested; no Azure or Databricks resources were modified during these tests.
- Phase 3.9 end-to-end validation and comprehensive operational documentation remain in progress.
- No automated environment promotion workflow is included.

## Future Enhancements

- Complete Phase 3.9 end-to-end validation and operational documentation.
- Test a real actionable Apply only in an explicitly authorized environment.
- Extend the environment configuration pattern without embedding environment values in resource definitions.
