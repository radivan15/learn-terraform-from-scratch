# Batasi versi Terraform CLI yang boleh menjalankan kode ini
terraform {
  required_version = "~> 1.16" # >= 1.16, < 2.0

  # Provider = plugin yang menerjemahkan HCL jadi API call ke AWS
  required_providers {
    aws = {
      source  = "hashicorp/aws" # diunduh dari registry.terraform.io
      version = "~> 6.0"        # >= 6.0, < 7.0
    }
  }
}

# Konfigurasi provider: region mana yang dipakai untuk API call
provider "aws" {
  region = "ap-southeast-1"
}


# Bucket penyimpan state semua environment (dev, prod)
# Nama bucket S3 harus unik global, jadi ganti suffix dengan milikmu sendiri
resource "aws_s3_bucket" "tfstate" {
  bucket = "untuk-belajar-terraform-radivan-bucket"
}

# Simpan setiap versi file state, supaya bisa rollback kalau state rusak
# Di provider AWS v4+, versioning adalah resource terpisah, bukan argumen di aws_s3_bucket
resource "aws_s3_bucket_versioning" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id # referensi ke bucket di atas → Terraform tahu urutannya

  versioning_configuration {
    status = "Enabled"
  }
}

# Kunci bucket dari akses publik — file state bisa berisi data sensitif
# Ditulis eksplisit walau AWS sudah default, supaya drift dari console terdeteksi di plan
resource "aws_s3_bucket_public_access_block" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id # referensi lagi → dibuat setelah bucket

  block_public_acls       = true # tolak ACL publik baru
  ignore_public_acls      = true # abaikan ACL publik yang sudah ada
  block_public_policy     = true # tolak bucket policy yang membuka akses publik
  restrict_public_buckets = true # batasi akses publik lewat policy yang sudah ada
}