data "http" "current_public_ip" {
  url = "https://checkip.amazonaws.com"
}

locals {
  administrator_public_ip = "${chomp(data.http.current_public_ip.response_body)}/32"
}
