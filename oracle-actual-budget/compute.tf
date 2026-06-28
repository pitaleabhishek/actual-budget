resource "oci_core_instance" "budget_node" {
  availability_domain = local.selected_availability_domain
  compartment_id      = var.compartment_ocid
  display_name        = var.instance_display_name
  shape               = var.instance_shape

  create_vnic_details {
    subnet_id        = oci_core_subnet.public.id
    assign_public_ip = var.assign_public_ip
    nsg_ids          = [oci_core_network_security_group.budget_node.id]
    display_name     = "${local.name_prefix}-primary-vnic"
    hostname_label   = var.hostname_label
  }

  source_details {
    source_type             = "image"
    source_id               = local.selected_image_id
    boot_volume_size_in_gbs = var.boot_volume_size_gb
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
    user_data           = base64encode(local.cloud_init)
  }

  dynamic "shape_config" {
    for_each = local.is_flex_shape ? [1] : []
    content {
      ocpus         = var.instance_ocpus
      memory_in_gbs = var.instance_memory_gb
    }
  }

  freeform_tags = local.merged_freeform_tags
  defined_tags  = var.defined_tags

  lifecycle {
    ignore_changes = [defined_tags]

    precondition {
      condition     = local.selected_image_id != ""
      error_message = "No compatible image found. Set image_ocid explicitly or adjust ubuntu_operating_system and ubuntu_operating_system_version."
    }
  }
}

data "oci_core_vnic_attachments" "budget_node" {
  compartment_id = var.compartment_ocid
  instance_id    = oci_core_instance.budget_node.id
}

data "oci_core_vnic" "budget_node_primary" {
  vnic_id = data.oci_core_vnic_attachments.budget_node.vnic_attachments[0].vnic_id
}
