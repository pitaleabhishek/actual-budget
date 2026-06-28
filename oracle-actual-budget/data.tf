data "oci_identity_availability_domains" "available" {
  compartment_id = var.tenancy_ocid
}

data "oci_core_images" "ubuntu" {
  count = var.image_ocid == "" ? 1 : 0

  compartment_id           = var.compartment_ocid
  operating_system         = var.ubuntu_operating_system
  operating_system_version = var.ubuntu_operating_system_version
  shape                    = var.instance_shape
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}
