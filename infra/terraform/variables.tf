variable "region"                { type = string  default = "us-east-1" }
variable "environment"           { type = string }
variable "service_name"          { type = string  default = "cicd-template-app" }
variable "image"                 { type = string }                # ghcr.io/...:sha-<sha>
variable "cpu"                   { type = string  default = "512" }
variable "memory"                { type = string  default = "1024" }
variable "desired_count"         { type = number  default = 2 }
variable "cluster_arn"           { type = string }
variable "subnet_ids"            { type = list(string) }
variable "security_group_id"     { type = string }
variable "execution_role_arn"    { type = string }
variable "task_role_arn"         { type = string }
variable "secrets_arn"           { type = string }
variable "blue_target_group_arn" { type = string }
