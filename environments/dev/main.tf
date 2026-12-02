terraform {
  required_version = "~> 1.16"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Simpan state di S3, bukan file lokal — bisa dipakai bersama tim/CI
  # Nilai di sini harus literal: backend dibaca saat init, sebelum variabel dievaluasi
  backend "s3" {
    bucket       = "untuk-belajar-terraform-radivan-bucket"
    key          = "environments/dev/terraform.tfstate" # path objek di bucket; prod nanti pakai key berbeda
    region       = "ap-southeast-1"
    use_lockfile = true # lock native via file .tflock di S3, tanpa DynamoDB
    encrypt      = true # enkripsi server-side untuk objek state
  }
}

provider "aws" {
  region = var.region

  # Tag ini otomatis ditempel ke semua resource yang mendukung tag
  default_tags {
    tags = {
      Project   = "learn-terraform"
      ManagedBy = "terraform"
    }
  }
}

module "vpc" {
  source = "../../modules/vpc"

  vpc_cidr = var.vpc_cidr
  name     = var.name
}

