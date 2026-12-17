variable "node_name" {
  description = "Proxmox node hosting the template and its clones."
  type        = string
  nullable    = false
}

variable "template_id" {
  description = "VM ID of a cloud-init template with a scsi0 boot disk."
  type        = number
  nullable    = false

  validation {
    condition     = var.template_id >= 100 && var.template_id == floor(var.template_id)
    error_message = "Use a numeric template ID of at least 100."
  }
}

variable "datastore_id" {
  description = "Storage for full clones, boot disks and cloud-init drives."
  type        = string
  nullable    = false
}

variable "bridge" {
  description = "Existing bridge for the guest network."
  type        = string
  nullable    = false
}

variable "username" {
  description = "Unprivileged cloud-init user."
  type        = string
  nullable    = false

  validation {
    condition     = trimspace(var.username) != "" && lower(trimspace(var.username)) != "root"
    error_message = "Specify a non-root cloud-init username."
  }
}

variable "ssh_public_keys" {
  description = "OpenSSH public keys for the cloud-init user."
  type        = list(string)
  nullable    = false

  validation {
    condition = length(var.ssh_public_keys) > 0 && alltrue([
      for key in var.ssh_public_keys : can(regex("^(ssh-|ecdsa-|sk-)[^ ]+ [A-Za-z0-9+/]+=*( [^\\r\\n]*)?$", trimspace(key)))
    ])
    error_message = "Supply one or more single-line OpenSSH public keys."
  }
}

variable "dns_servers" {
  description = "Optional DNS resolver addresses. Leave empty to inherit resolver settings."
  type        = list(string)
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for ip in var.dns_servers : can(cidrhost("${ip}/32", 0))])
    error_message = "DNS servers must be IP addresses."
  }
}

variable "vms" {
  description = "VM definitions keyed by stable guest hostname. Omit ipv4 to use DHCP."
  type = map(object({
    id         = number
    cores      = number
    memory_mib = number
    disk_gib   = number
    cpu_type   = optional(string)
    data_disks = optional(map(object({
      datastore_id = string
      size_gib     = number
      serial       = optional(string)
    })), {})
    ipv4 = optional(object({
      address = string
      gateway = string
    }))
  }))
  nullable = false

  validation {
    condition = length(var.vms) > 0 && alltrue([
      for name, vm in var.vms : can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", name)) &&
      vm.id >= 100 && vm.id != var.template_id &&
      alltrue([for n in [vm.id, vm.cores, vm.memory_mib, vm.disk_gib] : n > 0 && floor(n) == n])
    ])
    error_message = "Use DNS host labels, integer VM IDs starting at 100 distinct from the template and positive integral sizes."
  }

  validation {
    condition     = length(distinct([for vm in var.vms : vm.id])) == length(var.vms)
    error_message = "VM IDs must be unique."
  }

  validation {
    condition = alltrue([
      for vm in var.vms : vm.ipv4 == null ? true : (
        can(cidrnetmask(vm.ipv4.address)) && can(cidrnetmask("${vm.ipv4.gateway}/32")) &&
        split("/", vm.ipv4.address)[0] != vm.ipv4.gateway
      )
    ])
    error_message = "Static IPv4 requires an address with CIDR prefix and a separate gateway address."
  }

  validation {
    condition     = length(distinct([for vm in var.vms : split("/", vm.ipv4.address)[0] if vm.ipv4 != null])) == length([for vm in var.vms : vm if vm.ipv4 != null])
    error_message = "Each static IPv4 address must belong to only one VM."
  }
}
