# case-lab-infra

Terraform and Terragrunt code for the AWS side of my Kloia case: a small EKS platform running Google's Online Boutique.

The application, its CI and everything ArgoCD deploys live in [microservices-demo](https://github.com/CagatayTurunc/microservices-demo). This repo stops at the cluster boundary: network, EKS, ECR, IAM, and the AWS and Cloudflare resources the in-cluster tools depend on.

> The cluster and NAT gateway are currently torn down to save cost. The VPC, the ECR images and Vault's storage are still there.

## Layout

```
live/
  root.hcl                  provider, default tags, S3 backend
  lab/eu-west-1/<name>/     one directory and one state file per component
modules/                    the Terraform code behind each component
bootstrap/                  CNI, kube-proxy and CoreDNS, installed by hand
```

| Component | What it creates | Applied by |
| --- | --- | --- |
| `vpc` | 10.20.0.0/16 across 3 AZs, single NAT gateway | Pipeline |
| `ecr` | 11 repositories, immutable tags, last 5 images kept | Pipeline |
| `eks` | EKS 1.37, Spot node group (2 nodes, max 4) | Terminal |
| `github-actions-role` | OIDC role the app repo uses to push images | Terminal |
| `terraform-ci-roles` | Plan and apply roles for this repo's pipeline | Terminal |
| `vault` | KMS unseal key, DynamoDB storage, IAM role | Terminal |
| `cluster-autoscaler` | IAM role | Terminal |
| `lb-controller` | IAM role and the allowed IP list for the load balancer | Terminal |
| `cloudflare` | Tunnel, DNS, cache rule, rate limit | Terminal |

## Working on it

You need Terraform 1.10+, Terragrunt, and an AWS SSO profile for the lab account.

```
export AWS_PROFILE=kloialabs
aws sso login
cd live/lab/eu-west-1/<component>
terragrunt plan -out=tfplan
terragrunt apply tfplan
```

Two components read extra values from the environment, because neither belongs in Git:

- `lb-controller` needs `ALLOWED_CIDRS`, e.g. `203.0.113.10/32`. If it is missing, the list is emptied and nobody gets in.
- `cloudflare` needs `CLOUDFLARE_API_TOKEN`.

### Pipeline

A pull request that touches `vpc` or `ecr` gets the plan as a comment. Merging to `main` plans again and applies. If the plan deletes or replaces anything, the job fails and the change has to be made by hand.

The pipeline signs in through GitHub OIDC, so there are no stored AWS keys. The plan role is read-only.

### Creating the cluster from scratch

The order matters, because nodes never become `Ready` without a CNI:

1. Apply `vpc`.
2. Create the EKS control plane.
3. Put the new API endpoint in `bootstrap/kube-proxy.yaml`, then install kube-proxy and the CNI.
4. Apply the rest of `eks` to get the nodes, then install CoreDNS.
5. Apply `vault`, `cluster-autoscaler` and `lb-controller` again. Their trust policies point at the cluster's OIDC provider, which changes with every new cluster.

Versions and commands are in [bootstrap/README.md](bootstrap/README.md). From there, ArgoCD takes over from the other repo.

### Tearing it down

Remove any Kubernetes load balancer first, then destroy `eks`, then the network. Don't destroy `vault` unless you mean it: without the KMS key, its data can't be recovered.

## Decisions worth explaining

**EKS is not in the pipeline.** The account's permissions boundary doesn't let the pipeline create IAM roles, and EKS needs them. The module also makes whoever runs it cluster admin, so I kept that as a person rather than a CI role.

**No EKS add-ons.** `eks:CreateAddon` is denied in this account. The CNI, kube-proxy and CoreDNS are self-managed instead, so upgrades are manual.

**IRSA instead of Pod Identity.** The boundary doesn't allow `eks-auth`.

**Vault stores its data in DynamoDB.** An EBS volume is tied to one AZ, and Spot nodes can come back in another. It also means the secrets outlive the cluster.

**One NAT gateway, Spot nodes.** Both are cost choices for a lab. In production I would run a NAT gateway per AZ and keep some on-demand capacity.

**`kloia:lab=case` on everything.** The account policy only allows deleting resources that were tagged at creation, so the tag is set once in `root.hcl` as a default.
