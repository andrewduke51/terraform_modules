mock_provider "proxmox" {}

variables {
  node_name       = "example-node"
  template_id     = 9000
  datastore_id    = "example-storage"
  bridge          = "example0"
  username        = "ubuntu"
  ssh_public_keys = ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA test"]
  vms = {
    control  = { id = 101, cores = 2, memory_mib = 4096, disk_gib = 80 }
    worker-a = { id = 102, cores = 4, memory_mib = 8192, disk_gib = 80 }
    worker-b = { id = 103, cores = 4, memory_mib = 8192, disk_gib = 80 }
  }
}

run "three_full_clones" {
  command = plan
  assert {
    condition = length(output.vm_ids) == 3 && output.vm_ids["worker-b"] == 103 && alltrue([
      for name, vm in proxmox_virtual_environment_vm.this :
      vm.clone[0].full && vm.clone[0].vm_id == var.template_id &&
      vm.disk[0].size == 80 && vm.disk[0].datastore_id == var.datastore_id &&
      vm.cpu[0].cores == var.vms[name].cores && vm.memory[0].dedicated == var.vms[name].memory_mib &&
      vm.initialization[0].ip_config[0].ipv4[0].address == "dhcp"
    ])
    error_message = "Expected three independent clones with the requested disk, compute and DHCP settings."
  }
}

run "duplicate_ids" {
  command = plan
  variables {
    vms = {
      first  = { id = 101, cores = 2, memory_mib = 4096, disk_gib = 80 }
      second = { id = 101, cores = 2, memory_mib = 4096, disk_gib = 80 }
    }
  }
  expect_failures = [var.vms]
}

run "template_id_collision" {
  command = plan
  variables {
    template_id = 101
  }
  expect_failures = [var.vms]
}

run "reject_missing_keys" {
  command = plan
  variables {
    ssh_public_keys = []
  }
  expect_failures = [var.ssh_public_keys]
}

run "reject_bad_network" {
  command = plan
  variables {
    vms = {
      broken = {
        id   = 104, cores = 2, memory_mib = 4096, disk_gib = 80
        ipv4 = { address = "invalid", gateway = "invalid" }
      }
    }
  }
  expect_failures = [var.vms]
}

run "reject_empty_disk" {
  command = plan
  variables {
    vms = {
      broken = { id = 104, cores = 2, memory_mib = 4096, disk_gib = 0 }
    }
  }
  expect_failures = [var.vms]
}
