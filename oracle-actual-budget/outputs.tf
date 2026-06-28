output "instance_id" {
  description = "OCID of the Actual Budget instance."
  value       = oci_core_instance.budget_node.id
}

output "instance_state" {
  description = "Current lifecycle state of the instance."
  value       = oci_core_instance.budget_node.state
}

output "availability_domain" {
  description = "Availability domain where the instance is created."
  value       = oci_core_instance.budget_node.availability_domain
}

output "selected_image_id" {
  description = "Image OCID used for instance creation."
  value       = local.selected_image_id
}

output "vcn_id" {
  description = "Created VCN OCID."
  value       = oci_core_vcn.main.id
}

output "subnet_id" {
  description = "Created subnet OCID."
  value       = oci_core_subnet.public.id
}

output "nsg_id" {
  description = "Created network security group OCID."
  value       = oci_core_network_security_group.budget_node.id
}

output "instance_private_ip" {
  description = "Private IP of the primary VNIC."
  value       = data.oci_core_vnic.budget_node_primary.private_ip_address
}

output "instance_public_ip" {
  description = "Public IP of the primary VNIC."
  value       = data.oci_core_vnic.budget_node_primary.public_ip_address
}

output "ssh_command" {
  description = "Convenience SSH command."
  value       = "ssh ${var.deploy_user}@${data.oci_core_vnic.budget_node_primary.public_ip_address}"
}
