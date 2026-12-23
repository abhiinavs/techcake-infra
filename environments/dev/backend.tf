terraform {
  backend "s3" {
    bucket       = "techcake-infra-tfstate"
    key          = "dev/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
