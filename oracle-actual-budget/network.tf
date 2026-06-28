resource "oci_core_vcn" "main" {
  compartment_id = var.compartment_ocid
  cidr_block     = var.vcn_cidr
  display_name   = "${local.name_prefix}-vcn"
  dns_label      = var.vcn_dns_label

  freeform_tags = local.merged_freeform_tags
  defined_tags  = var.defined_tags
}

resource "oci_core_internet_gateway" "main" {
  compartment_id = var.compartment_ocid
  display_name   = "${local.name_prefix}-igw"
  vcn_id         = oci_core_vcn.main.id
  enabled        = true

  freeform_tags = local.merged_freeform_tags
  defined_tags  = var.defined_tags
}

resource "oci_core_route_table" "public" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${local.name_prefix}-public-rt"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.main.id
  }

  freeform_tags = local.merged_freeform_tags
  defined_tags  = var.defined_tags
}

resource "oci_core_subnet" "public" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.main.id
  cidr_block                 = var.subnet_cidr
  display_name               = "${local.name_prefix}-public-subnet"
  dns_label                  = var.subnet_dns_label
  route_table_id             = oci_core_route_table.public.id
  prohibit_public_ip_on_vnic = var.assign_public_ip ? false : true

  freeform_tags = local.merged_freeform_tags
  defined_tags  = var.defined_tags
}

resource "oci_core_network_security_group" "budget_node" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${local.name_prefix}-budget-nsg"

  freeform_tags = local.merged_freeform_tags
  defined_tags  = var.defined_tags
}

resource "oci_core_network_security_group_security_rule" "ingress_ssh" {
  network_security_group_id = oci_core_network_security_group.budget_node.id
  direction                 = "INGRESS"
  protocol                  = "6"
  source                    = var.admin_ingress_cidr
  source_type               = "CIDR_BLOCK"
  description               = "Allow SSH from admin ingress CIDR"

  tcp_options {
    destination_port_range {
      min = 22
      max = 22
    }
  }
}

resource "oci_core_network_security_group_security_rule" "ingress_ssh_setup" {
  network_security_group_id = oci_core_network_security_group.budget_node.id
  direction                 = "INGRESS"
  protocol                  = "6"
  source                    = var.setup_ingress_cidr
  source_type               = "CIDR_BLOCK"
  description               = "Allow SSH from setup ingress CIDR"

  tcp_options {
    destination_port_range {
      min = 22
      max = 22
    }
  }
}

resource "oci_core_network_security_group_security_rule" "egress_all" {
  network_security_group_id = oci_core_network_security_group.budget_node.id
  direction                 = "EGRESS"
  protocol                  = "all"
  destination               = "0.0.0.0/0"
  destination_type          = "CIDR_BLOCK"
  description               = "Allow all outbound traffic"
}
