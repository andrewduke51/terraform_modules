# Proxmox cloud-init VMs

Use Terraform 1.9 or later and configure the bpg/proxmox provider in your root module. Supply provider credentials through the controller environment. Keep the endpoint, VM inventory and state in the consuming project.

## Example

Replace RELEASE with an existing 2.0 tag. The machine running terraform init needs git, SSH authentication and a trusted GitHub host key.

```hcl
module "guests" {
  source = "git::ssh://git@github.com/andrewduke51/terraform_modules.git//proxmox/vm?ref=RELEASE"

  node_name       = var.node_name
  template_id     = var.template_id
  datastore_id    = var.datastore_id
  bridge          = var.bridge
  username        = var.username
  ssh_public_keys = var.ssh_public_keys
  dns_servers     = var.dns_servers
  vms = {
    control  = { id = 101, cores = 2, memory_mib = 4096, disk_gib = 80 }
    worker-a = { id = 102, cores = 4, memory_mib = 8192, disk_gib = 80 }
    worker-b = { id = 103, cores = 4, memory_mib = 8192, disk_gib = 80 }
  }
}
```

## Contract

- The template must be on the target node, support cloud-init and boot from scsi0. The target storage must accept VM images. Choose a disk size at least as large as the template disk. Shrinking a disk is unsupported.
- Each map key is both a stable Terraform resource key and a guest name. Renaming a key without a state move can replace a VM. Assign a distinct, unused numeric ID to each guest.
- Networking defaults to DHCP. For a static guest, add `ipv4 = { address = var.guest_cidr, gateway = var.gateway }` to that guest. The address includes its prefix. Supply resolver addresses via the optional dns_servers list.
- Pass only public SSH keys and a non-root username. Cloud-init runs at first boot. Manage subsequent operating system changes separately.
- The output `vm_ids` maps each guest name to its ID. The module starts VMs and enables boot on host startup.

## Tests

Run `terraform init -backend=false`, `terraform validate` and `terraform test` here. Mock plans exercise requested configuration and input validation without contacting a hypervisor. They cannot prove actual template compatibility, storage capacity or network reachability.
