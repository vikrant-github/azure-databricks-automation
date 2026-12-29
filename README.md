# Azure Databricks Terraform Automation

Infrastructure-as-code repository for provisioning Azure Databricks infrastructure and managing Databricks compute resources with Terraform.

## Overview

This repository separates Azure infrastructure lifecycle management from Databricks compute lifecycle management:

- The infrastructure root manages an Azure Resource Group and Azure Databricks Workspace.
- The compute root manages a Databricks cluster and a cluster policy.
- Reusable modules provide parameterized resource definitions.
- Development configuration is supplied through environment-specific `.tfvars` files.
- Terraform `moved` blocks preserve existing resource addresses during migration to modules.

The repository establishes the structure for repeatable provisioning and automation. PowerShell automation, cluster policy modularization, and end-to-end lifecycle automation are not yet implemented.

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
        CP["Databricks Cluster Policy (standalone)"]
    end

    subgraph ENV["Environment Configuration"]
        DEV["Development"]
        IE["infrastructure.tfvars.example"]
        CE["compute.tfvars.example"]
        DEV --- IE
        DEV --- CE
    end

    ENV -. supplies variables .-> INF
    ENV -. supplies variables .-> COMP
```

## Implementation Status

### Phase 1: Azure Infrastructure Automation

Implemented:

- Reusable Resource Group module.
- Reusable Azure Databricks Workspace module.
- AzureRM and AzAPI provider configuration.
- Parameterized resource names, region, SKU, tags, and workspace settings.
- Infrastructure Terraform root under `terraform/`.
- `moved` blocks for Resource Group and Workspace state-address migration.

### Phase 2: Databricks Compute Automation

Implemented:

- Reusable Databricks Cluster module.
- Independent Compute Terraform root under `terraform/compute/`.
- Parameterized runtime, node, security, Spark, tagging, and Azure availability settings.
- Standalone `databricks_cluster_policy.personal_compute` resource named `Personal Compute`.
- `prevent_destroy` lifecycle protection on the cluster policy.
- A `moved` block preserving the existing cluster state address during module migration.

The cluster policy is not yet modularized.

### Phase 3: Modularization and Automation

Implemented:

- Reusable modules for Resource Group, Workspace, and Cluster resources.
- Development infrastructure and compute configuration files.
- Sanitized `.tfvars.example` templates.
- Separate infrastructure and compute roots.
- Pinned provider versions and committed provider lock files.
- Git exclusions for Terraform state, plans, local configuration, and generated artifacts.
- State-safe resource migration using `moved` blocks.

Pending:

- Cluster Policy module.
- Reusable PowerShell automation scripts.
- Validation and safety-control automation.
- End-to-end lifecycle testing.
- Complete operational runbooks.

## Repository Structure

```text
azure-databricks-automation/
├── config/
│   └── environments/
│       └── development/
│           ├── infrastructure.tfvars.example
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
│   └── databricks-cluster/
│       ├── main.tf
│       ├── variables.tf
│       ├── outputs.tf
│       └── providers.tf
├── scripts/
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
│       ├── policy.tf
│       └── .terraform.lock.hcl
├── .gitignore
└── README.md
```

- `config/environments/` contains environment-specific variable inputs and sanitized templates.
- `modules/resource-group/` creates the Azure Resource Group.
- `modules/databricks-workspace/` creates the Azure Databricks Workspace through the AzAPI resource type.
- `modules/databricks-cluster/` creates the parameterized Databricks cluster.
- `terraform/` is the infrastructure Terraform root.
- `terraform/compute/` is the compute Terraform root.
- `scripts/` is reserved for planned automation. It does not currently contain implemented workflows.
- Create local `.tfvars` files from the corresponding examples; these files are intentionally excluded from Git.

## Technology Stack

| Technology | Version |
|---|---|
| Terraform CLI | 1.17.3 in the verified development environment |
| AzureRM provider | 5.16.0 |
| AzAPI provider | 2.9.0 |
| Databricks provider | 1.149.0 |
| Platform | Microsoft Azure |
| Automation shell | PowerShell, planned |

The Terraform configuration declares a minimum CLI version of `>= 1.5.0`. This is not the verified development CLI version; use Terraform 1.17.3 or a compatible release.

## Terraform State Management

The repository uses two independent state roots:

| Root | Managed resources |
|---|---|
| `terraform/` | Azure Resource Group and Azure Databricks Workspace |
| `terraform/compute/` | Databricks cluster and cluster policy |

Independent roots isolate infrastructure and compute operations and allow each lifecycle to be planned and applied separately. State files must not be merged or copied between roots.

Terraform `moved` blocks preserve resource identity when existing resource addresses move into reusable modules. Do not edit state files manually.

Neither Terraform state nor state backup files should be committed to Git.

## Configuration and Authentication

Environment settings are supplied with `.tfvars` files. Sanitized `.tfvars.example` files document the expected variable names without deployment-specific values.

- Actual `.tfvars` and `.tfvars.json` files are excluded from Git.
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
- PowerShell is required only when planned automation scripts are available.

Before running commands, confirm that the selected Azure subscription and Databricks profile are appropriate for the target environment.

## Usage

Run Infrastructure and Compute operations independently. Review plans before applying them.

### Infrastructure

From the repository root:

```powershell
cd terraform
terraform init
terraform validate
terraform plan -var-file="../config/environments/development/infrastructure.tfvars" -out=tfplan
terraform apply tfplan
```

Review the saved plan before applying; `terraform apply tfplan` applies the exact saved plan that was reviewed. Applying creates or changes Azure resources.

### Compute

From the repository root:

```powershell
cd terraform/compute
terraform init
terraform validate
terraform plan -var-file="../../config/environments/development/compute.tfvars" -out=tfplan
terraform apply tfplan
```

Review the saved plan before applying; `terraform apply tfplan` applies the exact saved plan that was reviewed. Applying creates or changes Databricks resources.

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

- PowerShell automation scripts are planned but not implemented.
- Cluster policy modularization is pending.
- Validation and safety controls are not fully automated.
- End-to-end lifecycle testing is pending.
- Operational documentation beyond this README is incomplete.
- No automated environment promotion workflow is included.

## Future Enhancements

- Add a reusable Cluster Policy module.
- Add repeatable PowerShell provisioning and validation workflows.
- Add automated safety checks and pre-apply validation.
- Add end-to-end lifecycle tests across infrastructure and compute roots.
- Add operational runbooks for initialization, migration, rollback, and recovery.
- Extend the environment configuration pattern without embedding environment values in resource definitions.
