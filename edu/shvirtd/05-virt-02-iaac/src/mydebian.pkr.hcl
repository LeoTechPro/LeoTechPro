packer {
  required_plugins {
    yandex = {
      version = ">= 1.1.2"
      source  = "github.com/hashicorp/yandex"
    }
  }
}

variable "folder_id" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "yc_token" {
  type      = string
  sensitive = true
}

source "yandex" "debian_docker" {
  disk_type           = "network-hdd"
  folder_id           = var.folder_id
  image_description   = "SHVIRTD: Debian 12 with Docker Engine, htop and tmux"
  image_name          = "netology-debian12-docker-${formatdate("YYYYMMDDhhmmss", timestamp())}"
  source_image_family = "debian-12"
  ssh_username        = "debian"
  subnet_id           = var.subnet_id
  token               = var.yc_token
  use_ipv4_nat        = true
  zone                = "ru-central1-a"
}

build {
  sources = ["source.yandex.debian_docker"]

  provisioner "shell" {
    script          = "install-docker.sh"
    execute_command = "chmod +x {{ .Path }}; sudo -n {{ .Path }}"
  }
}
