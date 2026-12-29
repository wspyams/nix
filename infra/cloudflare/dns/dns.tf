variable "zone" {
  type    = string
  default = "yamil.sh"
}

variable "server_address" {
  description = "Public address of the server."
  type        = string
}

variable "home_address" {
  description = "Address of the desktop on the tailnet."
  type        = string
}

locals {
  addresses = {
    api       = var.server_address
    firehose  = var.server_address
    derakkuma = var.home_address
  }

  found = {
    for name in keys(local.addresses) :
    name => [for r in data.cloudflare_dns_records.all.result : r.id if r.type == "A" && r.name == "${name}.${var.zone}"]
  }
}

data "cloudflare_zone" "this" {
  filter = {
    name = var.zone
  }
}

data "cloudflare_dns_records" "all" {
  zone_id = data.cloudflare_zone.this.zone_id
}

import {
  for_each = { for name, ids in local.found : name => ids[0] if length(ids) == 1 }
  to       = cloudflare_dns_record.this[each.key]
  id       = "${data.cloudflare_zone.this.zone_id}/${each.value}"
}

resource "cloudflare_dns_record" "this" {
  for_each = local.addresses

  zone_id = data.cloudflare_zone.this.zone_id
  type    = "A"
  name    = "${each.key}.${var.zone}"
  content = each.value
  ttl     = 1 # automatic
  proxied = false

  lifecycle {
    prevent_destroy = true

    precondition {
      condition     = length(local.found[each.key]) <= 1
      error_message = "A ${each.key}.${var.zone} exists more than once. Look at the zone and remove the wrong one first."
    }
  }
}

output "records" {
  value = { for name, r in cloudflare_dns_record.this : name => "${r.type} ${r.name} ${r.content}" }
}
