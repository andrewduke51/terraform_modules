resource "proxmox_virtual_environment_vm" "this" {
  for_each = var.vms

  name      = each.key
  vm_id     = each.value.id
  node_name = var.node_name
  started   = true
  on_boot   = true

  clone {
    vm_id        = var.template_id
    datastore_id = var.datastore_id
    full         = true
    retries      = 3
  }

  cpu {
    cores = each.value.cores
    type  = each.value.cpu_type
  }

  memory {
    dedicated = each.value.memory_mib
  }

  disk {
    interface    = "scsi0"
    datastore_id = var.datastore_id
    size         = each.value.disk_gib
  }

  dynamic "disk" {
    for_each = each.value.data_disks
    content {
      interface    = disk.key
      datastore_id = disk.value.datastore_id
      size         = disk.value.size_gib
      serial       = disk.value.serial
    }
  }

  network_device {
    bridge = var.bridge
    model  = "virtio"
  }

  initialization {
    datastore_id = var.datastore_id

    dynamic "dns" {
      for_each = length(var.dns_servers) == 0 ? [] : [var.dns_servers]
      content {
        servers = dns.value
      }
    }

    ip_config {
      ipv4 {
        address = each.value.ipv4 == null ? "dhcp" : each.value.ipv4.address
        gateway = try(each.value.ipv4.gateway, null)
      }
    }

    user_account {
      username = var.username
      keys     = [for key in var.ssh_public_keys : trimspace(key)]
    }
  }
}
