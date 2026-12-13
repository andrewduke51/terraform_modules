# Terraform modules

Reusable AWS and Proxmox modules. Configure credentials and state in the consuming root. Pin Git sources to a published tag.

## Migrating from 1.x

The 2.0 release moves AWS sources under `aws/`. Consumers pinned to `1.4.10` can migrate independently. Keep the existing module block labels, change the source path and release ref together, run `terraform init` and inspect the plan before applying. A directory move does not by itself change Terraform resource addresses.

| Previous path | Current path |
| --- | --- |
| ec2 | [aws/ec2](aws/ec2) |
| kms | [aws/kms](aws/kms) |
| s3-bucket | [aws/s3-bucket](aws/s3-bucket) |
| vpc | [aws/vpc](aws/vpc) |
| vpn_instance | [aws/vpn_instance](aws/vpn_instance) |

The legacy VPN module still uses SSH provisioners, copies a private key to the guest and uses the archived template provider. Review those constraints before reuse. Its syntax has been updated for current Terraform and AWS provider versions.

## Proxmox

[proxmox/vm](proxmox/vm) creates independent full clones from a cloud-init template. See the module guide for the SSH source, inputs and tests.

## Releases and validation

On master, CircleCI checks recursive formatting and runs provider validation and mocked Proxmox plans before publishing `2.0.<CircleCI build number>` on the tested commit. The release job requires a GitHub write key in Additional SSH Keys. No cloud credentials or apply are needed. Run `bash .circleci/validate.sh` from the repository root on Linux ARM64 or AMD64 to reproduce the checks.

For individual AWS modules, run `terraform init -backend=false` and `terraform validate` in each directory. Use an amd64 controller for the legacy template provider.

#### Using Terraform Format Hook
Run commands:
- `cp pre-commit-terraform-format.hook .git/hooks/pre-commit && chmod u+x .git/hooks/pre-commit`
- `chmod u+x .git/hooks/pre-commit`

Now, whenever you make changes to \*.tf files, terraform format will automatically format them for you upon commit.