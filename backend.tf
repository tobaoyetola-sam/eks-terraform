terraform {
  backend "s3" {
    bucket         = "terraform-state-085430451857-eu-west-1"
    key            = "staging/eks/terraform.tfstate"
    region         = "eu-west-1"
    encrypt        = true
    dynamodb_table = "terraform-state-locks"
  }
}
