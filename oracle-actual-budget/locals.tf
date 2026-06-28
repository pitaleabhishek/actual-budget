locals {
  name_prefix = "${var.project_name}-${var.environment}"

  selected_availability_domain = var.availability_domain != "" ? var.availability_domain : data.oci_identity_availability_domains.available.availability_domains[0].name

  selected_image_id = var.image_ocid != "" ? var.image_ocid : try(data.oci_core_images.ubuntu[0].images[0].id, "")

  is_flex_shape = endswith(var.instance_shape, ".Flex")

  merged_freeform_tags = merge(
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
      Stack       = "actual-budget"
    },
    var.freeform_tags
  )

  cloud_init = templatefile("${path.module}/cloud-init.yaml.tftpl", {
    deploy_user        = var.deploy_user
    timezone           = var.timezone
    admin_ingress_cidr = var.admin_ingress_cidr
  })
}
