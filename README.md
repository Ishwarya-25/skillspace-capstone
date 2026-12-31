# SkillSpace 2.0.0

Static campus-workshop portal. Reservations remain a browser-only simulation; there is no backend.

## Local checks

Requires Node.js 20+ and Python 3. Run from the repository root:

```sh
node --test tests/workshops.test.js
python3 -m http.server 8000 --bind 127.0.0.1 --directory site
```

Open http://localhost:8000/. The workflow validates HTML, CSS, JavaScript, JSON, Terraform formatting/validation, shell syntax, and monitoring YAML; it then packages only `site/`, stamps release 2.0.0 plus a run-attempt/commit build ID, and publishes the ZIP and SHA-256 as a workflow artifact.

## Azure ownership boundary

Terraform manages the team VNet, subnet, NSG, public IP, NIC, Ubuntu VM, and VM bootstrap in the trainer-assigned resource group. The VM attaches the trainer-provided user-assigned identity. The bootstrap installs Nginx, Azure CLI, Prometheus, node exporter, blackbox exporter, and Grafana; Grafana and exporters are not opened in the public NSG.

The trainer provides the existing resource group, artifact storage container, VM identity, and Terraform state storage/permissions. Do not create resource groups, identities, role definitions, role assignments, or federated credentials in this repository. Terraform uses the supplied state backend through OIDC.

OIDC is authentication, not Azure authorization. The trainer configures GitHub OIDC federation and the required Azure RBAC beforehand. The GitHub identity needs resource permissions in the assigned resource group, VM Run Command access, permission to attach the supplied UAMI, and Blob access to the supplied artifact and state containers. No client secret is used.

## GitHub configuration

Create a protected GitHub environment named `azure-deploy` and restrict it to `main`; configure required trainer reviewers. Set these repository variables (no client secret is used):

| Variable | Value |
| --- | --- |
| `AZURE_CLIENT_ID` | OIDC federated application client ID |
| `AZURE_TENANT_ID` | Entra tenant ID |
| `AZURE_SUBSCRIPTION_ID` | Approved subscription ID |
| `AZURE_RESOURCE_GROUP` | `RG-Birlasoft10` |
| `AZURE_LOCATION` | `centralindia` |
| `PROJECT_NAME` | `Skillspace` |
| `DEPLOYMENT_ENVIRONMENT` | `training` |
| `TEAM_NAME` | `Birlasoft10` |
| `VM_SIZE` | `Standard_B2ls_v2` |
| `VNET_ADDRESS_SPACE` | JSON list, for example `["10.40.0.0/16"]` |
| `SUBNET_ADDRESS_PREFIX` | Subnet CIDR, for example `10.40.1.0/24` |
| `VM_ADMIN_USERNAME` | Approved Linux username |
| `VM_SSH_PUBLIC_KEY` | Approved public SSH key only |
| `ALLOWED_SSH_CIDRS` | JSON list, for example `["103.178.166.150/32"]`; never allow `0.0.0.0/0` |
| `VM_MANAGED_IDENTITY_RESOURCE_ID` | `/subscriptions/44d80e79-9051-4a78-b819-ed7e1db15997/resourceGroups/RG-Birlasoft10/providers/Microsoft.ManagedIdentity/userAssignedIdentities/skillspace_id` |
| `VM_MANAGED_IDENTITY_CLIENT_ID` | `b7b1d9d8-0bf3-418f-923f-af866c02d043` |
| `ARTIFACT_STORAGE_ACCOUNT` | Trainer-provided private release storage account |
| `ARTIFACT_STORAGE_CONTAINER` | Trainer-provided release container |
| `TF_STATE_RESOURCE_GROUP` | Resource group containing the state account |
| `TF_STATE_STORAGE_ACCOUNT` | Trainer-provided state account |
| `TF_STATE_CONTAINER` | Trainer-provided private state container |
| `TF_STATE_KEY` | Team-specific state key |

Restrict the `azure-deploy` environment to `main` and configure the trainer-approved OIDC federation subject. Protect `main` with PR review and the `Validate and Test` status check. Pin any future actions to reviewed commit SHAs.

## Terraform

`infra/terraform.tfvars.example` shows the trainer-supplied values for local Terraform use. The GitHub workflow initializes the trainer-provisioned Azure Blob backend using repository variables. Local checks intentionally use no cloud backend or credentials.

```sh
terraform -chdir=infra init -backend=false -input=false
terraform -chdir=infra fmt -check -recursive
terraform -chdir=infra validate
```

Cloud-changing operations run through GitHub Actions. A reviewed push to `main` creates a Terraform plan, the protected environment gates application of that exact plan, and a later protected job deploys the exact package artifact. Do not run `terraform apply` locally for assessed releases.

## Releases and recovery

On a reviewed push to `main`, Actions verifies CI/package checks, writes the immutable ZIP and checksum under `<version>/<build-id>/` in the private Blob container, and invokes the VM through Azure Run Command. The VM downloads using its UAMI, verifies SHA-256 and embedded release metadata, atomically switches the Nginx release symlink, checks `/`, `/health.json`, and `/version.json`, and restores the previous link if smoke checks fail.

To roll back or redeploy, run `SkillSpace CI/CD` with `workflow_dispatch` on `main`, choose `rollback` or `redeploy`, and provide the exact retained version and build ID. The workflow does not rebuild during recovery. Terraform, release, and rollback jobs share a non-cancelling concurrency group.

## Monitoring and access

Prometheus scrapes node exporter and blackbox HTTP health checks every 15 seconds. Alert rules cover a down target and missing probe samples. The provisioned Grafana dashboard includes availability, latency, CPU, memory, and root disk panels; successful release operations add a Grafana annotation when Grafana is available. Grafana listens on loopback only. Bootstrap generates a random admin password in `/root/skillspace-grafana-admin-password` (mode 0600); retrieve it over approved SSH with `sudo cat`, then create a Viewer account for evaluators.

Use SSH forwarding to inspect the private services:

```sh
ssh -N -L 8080:127.0.0.1:80 -L 3000:127.0.0.1:3000 -L 9090:127.0.0.1:9090 <approved-user>@<vm-public-ip>
```

Then visit `http://localhost:8080/` and `http://localhost:3000/`. Keep Grafana/Prometheus/node/blackbox ports out of public NSG rules. Observe baseline and post-release metrics for at least five minutes when feasible; annotate v1/v2 runs and capture Azure Monitor VM CPU/Activity Log evidence separately.

## Verified lab deployment & recovery summary

- **Resource Group & VM:** `RG-Birlasoft10` / `Skillspace-Birlasoft10-training-vm` (`20.207.207.44`, private app/monitoring ports exposed only via SSH tunnel).
- **Retained `v1.0.0` Artifact:** Build `1-fa3ac02c292660f45d4f3dd126235547016e8064` (SHA-256: `56afd9d7677931a053e51bb5352c9fd759b30e8ca78d1a3e52168cc700cd9754`), verified via rollback in [Run #16](https://github.com/52914091404) (`1m 00s` job execution / `2m 36s` end-to-end with approval).
- **Live `v2.0.0` Release:** Build `19-1-a89320417b52fc1d475d7091dc4c56ca4d02861a`, verified in [Run #19](https://github.com/52916632262).
- **Evidence & Verification Summary:** See [`evidence/README.md`](evidence/README.md).
