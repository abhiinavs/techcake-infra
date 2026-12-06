terraform {
  backend "s3" {
    bucket       = "techcake-infra-tfstate-506456084381"
    key          = "staging/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
