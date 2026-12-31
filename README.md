# Azure Databricks Terraform Automation

Infrastructure-as-code repository for provisioning Azure Databricks infrastructure and managing Databricks compute resources with Terraform.

## Overview

This repository separates Azure infrastructure lifecycle management from Databricks compute lifecycle management:

- The infrastructure root manages an Azure Resource Group and Azure Databricks Workspace.
- The compute root manages a Databricks cluster and a cluster policy.
- Reusable modules provide parameterized resource definitions.
- Development configuration is supplied through environment-specific `.tfvars` files.
- Terraform `moved` blocks preserve existing resource addresses during migration to modules.

The repository provides reusable Terraform modules and PowerShell workflows for validation, planning, guarded apply, and targeted destroy operations. Phases 3.1–3.8 are complete; Phase 3.9 documentation is in progress. Mocked approval testing and the separately recorded Workspace and Compute lifecycle operations are documented below.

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

## Objectives

- Provision an Azure Databricks Workspace as the foundation for GenAI engineering and development.
- Configure classic Databricks compute for development and experimentation.
- Manage the Resource Group, Workspace, Cluster Policy, and Cluster through reusable Terraform modules while keeping Infrastructure and Compute in separate roots.
- Keep environment-specific values externalized in local `.tfvars` files.

## Diagram Component-to-Configuration Mapping

| Mermaid component | Terraform implementation | Configuration reference |
|---|---|---|
| Azure Subscription | `terraform/providers.tf`; subscription is supplied through the `subscription_id` input | [Azure Resource Group and Workspace Configuration](#azure-resource-group-and-workspace-configuration) |
| Infrastructure Terraform Root | `terraform/` | [Azure Resource Group and Workspace Configuration](#azure-resource-group-and-workspace-configuration) |
| Resource Group Module | `modules/resource-group/` | [Azure Resource Group and Workspace Configuration](#azure-resource-group-and-workspace-configuration) |
| Databricks Workspace Module | `modules/databricks-workspace/` | [Azure Resource Group and Workspace Configuration](#azure-resource-group-and-workspace-configuration) |
| Azure Databricks Workspace | `module.databricks_workspace.azapi_resource.databricks_workspace` | [Azure Resource Group and Workspace Configuration](#azure-resource-group-and-workspace-configuration) |
| Compute Terraform Root | `terraform/compute/` | [Databricks Cluster Configuration](#databricks-cluster-configuration); [Cluster Policy Configuration](#cluster-policy-configuration) |
| Databricks Cluster Policy Module | `modules/databricks-cluster-policy/` | [Cluster Policy Configuration](#cluster-policy-configuration) |
| Databricks Cluster Module | `modules/databricks-cluster/` | [Databricks Cluster Configuration](#databricks-cluster-configuration) |
| Environment Configuration | `config/environments/development/` | [Environment Configuration Files](#environment-configuration-files) |
| Development | `config/environments/development/` | [Environment Configuration Files](#environment-configuration-files) |
| `infrastructure.tfvars.example` | `config/environments/development/infrastructure.tfvars.example` | [Environment Configuration Files](#environment-configuration-files) |
| `compute.tfvars.example` | `config/environments/development/compute.tfvars.example` | [Environment Configuration Files](#environment-configuration-files) |
| PowerShell Automation | `scripts/deploy.ps1`, `scripts/terraform-common.ps1` | [Usage](#usage); [Plan Safety and Approval](#plan-safety-and-approval) |

## Azure Resource Group and Workspace Configuration

| Parameter | Configured value |
|---|---|
| Resource Group | `rg-databricks-genai` |
| Azure Region | `eastus` |
| Databricks Workspace | `databricks-genai-workspace` |
| Workspace SKU | `premium` (Premium) |
| Workspace deployment model | `Hybrid` |
| Managed Resource Group | `databricks-managed-rg` |
| Public IP | Disabled (`enable_no_public_ip = true`, mapped to `enableNoPublicIp = true`) |
| Subscription ID | Supplied through the local `subscription_id` input; value omitted |
| Terraform root | `terraform/` |
| Resource Group module and resource | `modules/resource-group/`; `module.resource_group.azurerm_resource_group.databricks` |
| Workspace module and resource | `modules/databricks-workspace/`; `module.databricks_workspace.azapi_resource.databricks_workspace` |

## Databricks Cluster Configuration

| Parameter | Configured value |
|---|---|
| Cluster Name | `genai-engineering-dev-classic` |
| Cluster kind and shape | `kind = "CLASSIC_PREVIEW"`; single-node (`is_single_node = true`, `num_workers = 0`) |
| Databricks Runtime | `17.3.x-scala2.13` |
| Worker Node Type | `Standard_D4ds_v4` |
| Driver Node Type | `Standard_D4ds_v4` |
| Auto Termination | 30 minutes |
| Data Security Mode | `SINGLE_USER` |
| Cluster Policy | `Personal Compute` |
| Terraform module | `modules/databricks-cluster/` |
| Terraform resource | `module.databricks_cluster.databricks_cluster.genai_engineering_dev_classic` |

## Cluster Policy Configuration

| Parameter | Configured value |
|---|---|
| Policy Name | `Personal Compute` |
| Policy Family | `personal-vm` |
| Configured description | “Use with small-to-medium data or libraries like pandas and scikit-learn. Spark runs in local mode.” |
| Terraform module | `modules/databricks-cluster-policy/` |
| Terraform resource | `module.databricks_cluster_policy.databricks_cluster_policy.personal_compute` |
| Cluster integration | The policy module’s `policy_id` output is supplied to the Cluster module as `policy_id`. |

## Environment Configuration Files

| File | Purpose |
|---|---|
| `infrastructure.tfvars` | Local Azure Resource Group and Workspace values |
| `infrastructure.tfvars.example` | Sanitized Workspace configuration template |
| `compute.tfvars` | Local Databricks compute and policy values |
| `compute.tfvars.example` | Sanitized compute configuration template |

The actual `.tfvars` files are local and Git-ignored. The `.tfvars.example` files provide sanitized templates; do not place Workspace URLs, IDs, subscription IDs, credentials, or other sensitive values in the README.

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
- PowerShell automation for component-specific validation, planning, guarded apply, and targeted destroy operations.
- Plan inspection and safety checks, including no-op apply skipping.

`scripts/deploy.ps1` selects the Terraform root and matching environment variable file for each component. Infrastructure and Compute are always planned and applied independently.

### Phase 3.7: PowerShell Automation

Completed:

- Shared PowerShell helpers in `scripts/terraform-common.ps1`.
- Component and environment selection, Terraform availability/path checks, initialization, validation, and saved-plan generation in `scripts/deploy.ps1`.
- Saved-plan JSON inspection from the relevant Terraform root.
- Safety checks that block deletions and replacements, reject unsafe plan metadata, and fail closed when inspection or validation fails.
- Targeted destroy checks that require exactly one deletion at the expected resource address before prompting for approval.
- No-op detection that skips apply without treating `applyable = false` as an error when there are no actionable resource or output changes.
- Explicit `APPLY` confirmation before applying an actionable, applyable, non-destructive saved plan.
- Existing mocked safety tests and the mocked actionable-plan approval workflow passed. The approval test intercepted Terraform apply; it did not modify infrastructure.

### Phase 3.8: Safety-Control Assessment

Completed: the safety-control assessment is complete.

### Phase 3.9: End-to-End Validation and Documentation

In progress:

- Both Terraform roots initialized using their existing provider lock files.
- Infrastructure and Compute validation and plans passed; both plans reported no changes.
- Infrastructure and Compute no-op Apply workflows passed and skipped Apply automatically.
- End-to-end validation and comprehensive operational documentation remain in progress. The no-op Apply workflows skipped Apply; actual lifecycle changes are described below.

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
- `scripts/terraform-common.ps1` defines shared execution, normal-plan safety, and targeted-destroy safety functions.
- `scripts/deploy.ps1` runs the selected component and environment workflow.
- Create local `.tfvars` files from the corresponding examples; these files are intentionally excluded from Git.

## Technology Stack

| Technology | Version |
|---|---|
| Terraform CLI | 1.17.3 in the verified development environment |
| AzureRM provider | 5.16.0 |
| AzAPI provider | 2.9.0 |
| Databricks provider | 1.149.0 |
| Databricks CLI | 1.30.0 for the recorded lifecycle operations |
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

### Targeted Destroy

The `destroy` action is a separate, guarded workflow for the selected component. It creates a targeted destroy plan, verifies that the plan contains exactly one deletion for the expected resource, displays it, and requires typing `DESTROY` before applying the saved plan. See [Workspace and Cluster Lifecycle Operations](#workspace-and-cluster-lifecycle-operations) for the lifecycle sequence and target addresses.

## Plan Safety and Approval

Before apply, `Test-TerraformPlanSafety` runs `terraform show -json` from the selected Terraform root and validates the plan JSON:

- Requires a valid `format_version`, Boolean `errored`, `complete`, and `applyable` metadata, a `resource_changes` array, and action arrays containing only Terraform plan actions (`no-op`, `create`, `read`, `update`, or `delete`). It blocks `errored = true` and `complete = false`.
- Handles missing or null `output_changes` as no output changes; a non-null value must be an output-change object with well-formed action arrays.
- Treats any resource action other than `no-op` as actionable and blocks resource actions containing `delete`, including replacements in either action order.
- Treats output actions other than `no-op` as actionable, but never interprets output changes as resource deletions or replacements.
- Requires `applyable = true` when resource or output changes are actionable. A genuine no-op is accepted even when `applyable = false`.
- Fails closed if `terraform show` fails, JSON parsing fails, required data is missing or malformed, or plan metadata is invalid.
- Skips apply for no-op plans; for actionable, applyable, non-destructive plans, displays the exact saved plan and requires explicit `APPLY` confirmation before applying it.

Mocked tests cover output-only changes and verify they are not misclassified as no-op. A separate mocked approval test confirmed that an approved actionable plan reaches the intercepted Terraform apply command exactly once. That mock did not modify infrastructure; separate actual lifecycle operations are documented below.

## Workspace and Cluster Lifecycle Operations

This section records the verified latest lifecycle execution. Infrastructure and Compute remain independent Terraform roots and states. Commands shown as executed below are from the supplied execution history; pending and reference operations are identified separately. Workspace IDs and URLs are placeholders and must not be published.

### 1. Inspect cluster state, then destroy the Terraform-managed cluster

The cluster was checked with:

```powershell
databricks clusters list
```

The `genai-engineering-dev-classic` cluster was already `TERMINATED` when this sequence began. Its ID is intentionally represented as `<CLUSTER_ID>`. No CLI termination command was run during this sequence.

The Terraform cluster destruction was executed with:

```powershell
.\scripts\deploy.ps1 -Component Compute -Environment development -Action destroy
```

Terraform initialized using the existing provider lock file, generated a targeted destroy plan for `module.databricks_cluster.databricks_cluster.genai_engineering_dev_classic`, and the safety check confirmed exactly one deletion. After explicit `DESTROY` confirmation, the saved plan applied successfully: 0 added, 0 changed, 1 destroyed. The Cluster Policy was not targeted or destroyed.

### 2. Destroy the Workspace and verify Resource Groups

The targeted Infrastructure destruction was executed with:

```powershell
.\scripts\deploy.ps1 -Component Infrastructure -Environment development -Action destroy
```

Workspace destruction completed successfully: 0 added, 0 changed, 1 destroyed. The Workspace module uses:

```hcl
delete_query_parameters = {
  forceDeletion = ["true"]
}
```

This permits the Databricks-managed Resource Group to be deleted with the Workspace. The targeted destroy workflow protects the parent Resource Group.

The following exact Azure CLI command was executed:

```powershell
az group exists --name "<MANAGED_RESOURCE_GROUP_NAME>"; az group exists --name "<PARENT_RESOURCE_GROUP>"
```

It returned `false` for the Databricks-managed Resource Group and `true` for the parent Resource Group. Workspace absence was independently verified with:

```powershell
az databricks workspace show --resource-group "<PARENT_RESOURCE_GROUP>" --name "<WORKSPACE_NAME>" --query "{Name:name, ProvisioningState:provisioningState}" -o table
```

The command returned `(ResourceNotFound) The Resource was not found.`

### 3. Recreate and verify the Workspace

The Infrastructure plan was generated with:

```powershell
.\scripts\deploy.ps1 -Component Infrastructure -Environment development -Action plan
```

It proposed only the Workspace creation: 1 to add, 0 to change, 0 to destroy, targeting `module.databricks_workspace.azapi_resource.databricks_workspace`. The plan retained the configured region (`eastus`), Premium SKU, Hybrid compute mode, `enableNoPublicIp = true`, API version `Microsoft.Databricks/workspaces@2025-10-01-preview`, and Workspace name `<WORKSPACE_NAME>`.

Workspace recreation was applied through the guarded workflow:

```powershell
.\scripts\deploy.ps1 -Component Infrastructure -Environment development -Action apply
```

The apply succeeded: 1 added, 0 changed, 0 destroyed. The recreated Workspace has a new Workspace ID and URL; the old endpoint is no longer valid. The resulting ID and URL are omitted.

Provisioning was verified with:

```powershell
az databricks workspace show --resource-group "<PARENT_RESOURCE_GROUP>" --name "<WORKSPACE_NAME>" --query "{Name:name, WorkspaceId:workspaceId, ProvisioningState:provisioningState, WorkspaceUrl:workspaceUrl}" -o table
```

The reported provisioning state was `Succeeded`. Workspace ID and URL are represented here only by `<NEW_WORKSPACE_ID>` and `<NEW_WORKSPACE_URL>`.

### 4. Reconfigure Databricks CLI authentication

The user-specific `.databrickscfg` is local and must not be committed. Initially, `DEFAULT` referred to the old Workspace and was invalid:

```text
Name: DEFAULT (Default)
Host: <OLD_WORKSPACE_URL>
Valid: NO
```

To update the local profile manually, open `.databrickscfg` in Notepad:

```powershell
notepad "$env:USERPROFILE\.databrickscfg"
```

Under the `DEFAULT` profile, change `host` to the newly recreated Workspace URL, then save the file and close Notepad. The relevant profile shape is:

```ini
[DEFAULT]
host = <NEW_WORKSPACE_URL>
```

The initial OAuth attempt with `--profile DEFAULT` failed while that profile still had the old host. After updating the host, OAuth authentication succeeded. Complete OAuth login only after the manual edit:

```powershell
databricks auth login --host "<WORKSPACE_URL>" --profile DEFAULT
```

Verify the profile:

```powershell
databricks auth profiles
```

The recorded result showed `DEFAULT` as the default profile, pointed at the intended Workspace URL, and `Valid: YES`. The successful OAuth flow displayed an authentication confirmation for the new Workspace. This profile check preceded the Compute plan diagnosis: the host and OAuth status were valid, but the profile still contained the old `workspace_id`, which was corrected in Step 6. Do not publish the local profile, URL, or credentials.

### 5. Update Compute configuration and verify CLI connectivity

The local development configuration at `config/environments/development/compute.tfvars` was updated to replace the previous Workspace URL:

```hcl
workspace_host            = "<NEW_WORKSPACE_URL>"
databricks_config_profile = "DEFAULT"
```

This file is Git-ignored; do not publish its contents or the actual Workspace URL.

Connectivity to the recreated Workspace was verified with:

```powershell
databricks workspace list /
```

The command succeeded and returned `/Repos`, `/Users`, and `/Shared`. Directory IDs are omitted.

The Compute state migration from the earlier lifecycle cycle remains documented here for historical context. After the old Workspace had been destroyed, it used:

```powershell
terraform -chdir=terraform/compute state pull | Out-File -Encoding utf8 .\pre-workspace-migration.tfstate
terraform -chdir=terraform/compute state rm module.databricks_cluster_policy.databricks_cluster_policy.personal_compute
```

The backup was created before removing the old Cluster Policy reference. `terraform state rm` removes the address from Terraform state only; it does not delete a live Databricks policy. The state backup contains sensitive infrastructure data and must remain local.

### 6. Correct stale Workspace references and recreate Compute resources

The first Compute plan was run after the configuration and CLI host had been updated:

```powershell
.\scripts\deploy.ps1 -Component Compute -Environment development -Action plan
```

Terraform initialized successfully using the locked Databricks provider version `1.149.0`, but planning failed because the local `DEFAULT` profile still contained the old Workspace ID:

```text
workspace_id mismatch:
the provider is configured with workspace_id <OLD_WORKSPACE_ID>
but the host resolves to workspace <NEW_WORKSPACE_ID>
```

The provider configuration was inspected with:

```powershell
Get-Content .\terraform\compute\providers.tf
```

It contained:

```hcl
provider "databricks" {
  host    = var.workspace_host
  profile = var.databricks_config_profile
}
```

This block does not explicitly set `workspace_id`. The environment-variable check was:

```powershell
Write-Output "DATABRICKS_WORKSPACE_ID=$env:DATABRICKS_WORKSPACE_ID"
```

It returned an empty value. Inspection showed the old Workspace ID remained in the local `.databrickscfg`.

The local `DEFAULT` profile's `workspace_id` was corrected to the new Workspace ID. Its redacted form is:

```ini
[DEFAULT]
host = <NEW_WORKSPACE_URL>
workspace_id = <NEW_WORKSPACE_ID>
```

After that correction, the Compute plan was run again:

```powershell
.\scripts\deploy.ps1 -Component Compute -Environment development -Action plan
```

It resolved the initial mismatch but failed while refreshing the Cluster Policy:

```text
cannot read cluster policy:
failed to validate workspace_id:
provider is configured for workspace <NEW_WORKSPACE_ID>
but got <OLD_WORKSPACE_ID> in provider_config
```

The state entry was inspected with:

```powershell
terraform -chdir=terraform/compute state show module.databricks_cluster_policy.databricks_cluster_policy.personal_compute
```

It confirmed the stale Workspace ID in `provider_config`:

```hcl
provider_config {
  workspace_id = "<OLD_WORKSPACE_ID>"
}
```

Before removing the stale address, Compute state was backed up locally:

```powershell
terraform -chdir=terraform/compute state pull | Out-File -Encoding utf8 .\compute-pre-policy-state-cleanup.tfstate
```

Then the stale Cluster Policy address was removed:

```powershell
terraform -chdir=terraform/compute state rm module.databricks_cluster_policy.databricks_cluster_policy.personal_compute
```

This removed only the state reference associated with the destroyed Workspace; it did not delete a live Databricks resource. The backup was not restored, and no state import was performed. Keep the backup local and do not commit it.

The subsequent Compute plan succeeded:

```powershell
.\scripts\deploy.ps1 -Component Compute -Environment development -Action plan
```

It proposed `2 to add, 0 to change, 0 to destroy`: the Cluster Policy at `module.databricks_cluster_policy.databricks_cluster_policy.personal_compute` and the Cluster at `module.databricks_cluster.databricks_cluster.genai_engineering_dev_classic`. The saved plan was reviewed; plan metadata checks passed and no deletion or replacement was detected.

The Compute apply was executed through the guarded workflow:

```powershell
.\scripts\deploy.ps1 -Component Compute -Environment development -Action apply
```

The automation generated and analyzed the plan, displayed the saved plan, required explicit `APPLY` confirmation, and applied it. Cluster Policy and Databricks Cluster creation completed successfully.

The recreated cluster was verified with:

```powershell
databricks clusters list
```

The `genai-engineering-dev-classic` cluster was reported as `RUNNING`. Its cluster ID is omitted.

### 7. Remaining lifecycle validation

Compute recreation is complete and the cluster is running. Notebook validation against this recreated cluster has **not** been performed. Final cluster termination after notebook validation, if that remains the intended next lifecycle step, is also pending. Do not treat either as completed.

### Command and state-operation distinctions

| Operation | Meaning | Latest-cycle status |
|---|---|---|
| `databricks clusters delete "<CLUSTER_ID>"` | Terminates a cluster through the Databricks CLI; it does not remove its Terraform state address. | Not run; cluster was already terminated at initial inspection. |
| Compute Terraform `-Action destroy` | Destroys the Terraform-managed cluster resource using a targeted saved plan. | Completed; one cluster resource destroyed. |
| Infrastructure Terraform `-Action destroy` | Destroys the Azure Databricks Workspace; `forceDeletion` permits deletion of its managed Resource Group. | Completed; parent Resource Group preserved. |
| `terraform state rm` | Removes a Terraform state reference without deleting a live resource. | Recorded in both the earlier migration and the latest stale-policy cleanup. |

Infrastructure and Compute state files remain independent and must never be merged.

### Troubleshooting: Workspace recreation and Compute

These were corrective actions for this Workspace recreation and stale-state situation, not steps to repeat automatically in every deployment.

| Issue | Observed cause | Verified resolution |
|---|---|---|
| Workspace ID mismatch during the initial Compute plan | `.databrickscfg` `DEFAULT` still contained the old `workspace_id`, although its host had been updated. | Updated `workspace_id` in the local `DEFAULT` profile to the new Workspace ID. |
| Cluster Policy refresh failed with a Workspace ID mismatch | The Cluster Policy state entry retained the old ID in `provider_config`. | Backed up Compute state, then removed the stale policy address with `terraform state rm`; this did not delete a live resource. |
| PowerShell reported `databricks_config_profile` as an unrecognized command | An HCL variable assignment was entered directly in PowerShell. | Put the assignment in `compute.tfvars` instead of executing it as a PowerShell command. Terraform variable assignments belong in `.tfvars` files, not directly in PowerShell. |
| Databricks CLI `DEFAULT` profile initially referred to the old Workspace | Its host initially pointed to the old Workspace URL. The host was subsequently updated and OAuth authentication succeeded, but `workspace_id` remained the old Workspace ID, causing the initial Compute plan to fail. | Updated the host and completed OAuth; after the plan exposed the stale ID, corrected `workspace_id` in the local `DEFAULT` profile. |

For the local profile correction, the file was opened with:

```powershell
notepad "$env:USERPROFILE\.databrickscfg"
```

The relevant redacted values are:

```ini
[DEFAULT]
host = <NEW_WORKSPACE_URL>
workspace_id = <NEW_WORKSPACE_ID>
```

The PowerShell/HCL correction belongs in the Git-ignored configuration file:

```hcl
workspace_host            = "<NEW_WORKSPACE_URL>"
databricks_config_profile = "DEFAULT"
```

## Validation and Testing Results

The earlier no-op and saved-plan results below are from the validation cycle before the latest Workspace recreation. The latest post-recreation Compute results are listed separately at the end of the table.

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
| Databricks CLI connectivity to recreated Workspace using `databricks workspace list /` | PASS |
| Compute Terraform plan after correcting the CLI profile and stale state | PASS; 2 to add, 0 to change, 0 to destroy |
| Latest Compute plan safety analysis | PASS; no deletion or replacement |
| Cluster Policy recreation | PASS |
| Databricks Cluster recreation | PASS |
| Final Databricks cluster state after recreation | PASS; `RUNNING` |

The no-op Apply workflows skipped Terraform Apply and did not modify resources. In the latest lifecycle sequence, Terraform destroyed the Compute cluster and Workspace, recreated the Workspace, then corrected the Compute profile and stale policy state before recreating the Cluster Policy and cluster. The recreated cluster was verified as `RUNNING`. Notebook validation and final cluster termination remain pending. Earlier mocked approval results are separate from these real resource operations.

## Git and Security Practices

The repository excludes:

- Local `.tfvars` and `.tfvars.json` files.
- Databricks CLI `.databrickscfg` files and `*.token` files.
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

- Notebook validation against the recreated cluster has not been performed; final cluster termination after validation remains pending.
- Phase 3.9 end-to-end validation and comprehensive operational documentation remain in progress.
- The notebook invocation is not available in the execution record; no command or successful notebook result is claimed.
- No automated environment promotion workflow is included.

## Future Enhancements

- Complete Phase 3.9 end-to-end validation and operational documentation.
- Complete notebook validation and the remaining documented cluster lifecycle step.
- Extend the environment configuration pattern without embedding environment values in resource definitions.
