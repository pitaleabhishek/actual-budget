variable "tenancy_ocid" {
  description = "OCI tenancy OCID."
  type        = string
}

variable "user_ocid" {
  description = "OCI user OCID used by Terraform."
  type        = string
}

variable "compartment_ocid" {
  description = "OCI compartment OCID where resources are created."
  type        = string
}

variable "fingerprint" {
  description = "Fingerprint of the OCI API key for the Terraform user."
  type        = string
}

variable "private_key_path" {
  description = "Absolute path to OCI API private key PEM file on local machine."
  type        = string
}

variable "private_key_password" {
  description = "Passphrase for OCI API private key if encrypted."
  type        = string
  default     = null
  sensitive   = true
}

variable "region" {
  description = "OCI region code."
  type        = string
  default     = "us-ashburn-1"
}

variable "project_name" {
  description = "Project identifier used in naming and tags."
  type        = string
  default     = "actual-budget"
}

variable "environment" {
  description = "Environment name."
  type        = string
  default     = "prod"
}

variable "instance_display_name" {
  description = "Display name for the Actual Budget VM."
  type        = string
  default     = "actual-budget-1"
}

variable "hostname_label" {
  description = "Hostname label for primary VNIC in subnet DNS."
  type        = string
  default     = "budget"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,14}$", var.hostname_label))
    error_message = "hostname_label must be 1-15 chars, start with a letter, and contain only lowercase letters, digits, or hyphens."
  }
}

variable "instance_shape" {
  description = "OCI compute shape. VM.Standard.A1.Flex for Always Free tier."
  type        = string
  default     = "VM.Standard.A1.Flex"
}

variable "instance_ocpus" {
  description = "OCPU count for Flex shapes."
  type        = number
  default     = 1
}

variable "instance_memory_gb" {
  description = "Memory in GB for Flex shapes."
  type        = number
  default     = 6
}

variable "availability_domain" {
  description = "Optional explicit AD name. Leave empty to auto-pick first AD."
  type        = string
  default     = ""
}

variable "image_ocid" {
  description = "Optional explicit image OCID. Leave empty to auto-select Ubuntu image."
  type        = string
  default     = ""
}

variable "ubuntu_operating_system" {
  description = "Operating system name for image data lookup."
  type        = string
  default     = "Canonical Ubuntu"
}

variable "ubuntu_operating_system_version" {
  description = "Operating system version for image data lookup."
  type        = string
  default     = "24.04"
}

variable "boot_volume_size_gb" {
  description = "Boot volume size in GB."
  type        = number
  default     = 50
}

variable "ssh_public_key" {
  description = "SSH public key line that will be added to instance metadata."
  type        = string
}

variable "admin_ingress_cidr" {
  description = "CIDR allowed to SSH into the VM."
  type        = string

  validation {
    condition     = can(cidrhost(var.admin_ingress_cidr, 0))
    error_message = "admin_ingress_cidr must be a valid CIDR block, for example 203.0.113.10/32."
  }
}

variable "assign_public_ip" {
  description = "Whether to assign a public IP to the VM primary VNIC."
  type        = bool
  default     = true
}

variable "vcn_cidr" {
  description = "CIDR for the new VCN."
  type        = string
  default     = "10.77.0.0/16"

  validation {
    condition     = can(cidrhost(var.vcn_cidr, 0))
    error_message = "vcn_cidr must be a valid CIDR block."
  }
}

variable "subnet_cidr" {
  description = "CIDR for the public subnet."
  type        = string
  default     = "10.77.10.0/24"

  validation {
    condition     = can(cidrhost(var.subnet_cidr, 0))
    error_message = "subnet_cidr must be a valid CIDR block."
  }
}

variable "vcn_dns_label" {
  description = "DNS label for the VCN."
  type        = string
  default     = "budgetvcn"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,14}$", var.vcn_dns_label))
    error_message = "vcn_dns_label must be 1-15 chars, start with a letter, and contain only lowercase letters and digits."
  }
}

variable "subnet_dns_label" {
  description = "DNS label for the subnet."
  type        = string
  default     = "budget"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,14}$", var.subnet_dns_label))
    error_message = "subnet_dns_label must be 1-15 chars, start with a letter, and contain only lowercase letters and digits."
  }
}

variable "deploy_user" {
  description = "Bootstrap deploy user created by cloud-init."
  type        = string
  default     = "actual-budget"
}

variable "timezone" {
  description = "Host timezone."
  type        = string
  default     = "UTC"
}

variable "setup_ingress_cidr" {
  description = "Temporary CIDR for initial SSH setup from another machine."
  type        = string
  default     = "173.70.53.152/32"

  validation {
    condition     = can(cidrhost(var.setup_ingress_cidr, 0))
    error_message = "setup_ingress_cidr must be a valid CIDR block."
  }
}

variable "freeform_tags" {
  description = "Additional OCI freeform tags."
  type        = map(string)
  default     = {}
}

variable "defined_tags" {
  description = "Additional OCI defined tags."
  type        = map(string)
  default     = {}
}
