variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefix used for naming resources"
  type        = string
  default     = "homelab-cpu-asg"
}

variable "instance_type" {
  description = "EC2 instance type (t3.micro is free-tier eligible on new accounts)"
  type        = string
  default     = "t3.micro"
}

variable "asg_min_size" {
  type    = number
  default = 1
}

variable "asg_max_size" {
  type    = number
  default = 4
}

variable "asg_desired_capacity" {
  type    = number
  default = 1
}

variable "key_name" {
  description = "Optional EC2 key pair name for SSH access. Leave blank to rely on SSM Session Manager only."
  type        = string
  default     = ""
}

variable "enable_ssh" {
  description = "If true, opens port 22 to ssh_ingress_cidr. Requires key_name to also be set."
  type        = bool
  default     = false
}

variable "ssh_ingress_cidr" {
  description = "CIDR allowed to SSH in, only used if enable_ssh = true"
  type        = string
  default     = "0.0.0.0/0"
}

variable "scale_out_threshold" {
  description = "CPU% average above which we scale out"
  type        = number
  default     = 60
}

variable "scale_in_threshold" {
  description = "CPU% average below which we scale in"
  type        = number
  default     = 30
}
