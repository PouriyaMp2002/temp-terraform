locals {
  name_prefix = "${var.project_name}-${var.environment}"

  base_subnets = {
    public-a = {
      tier    = "public"
      az_key  = "a"
      newbits = 8
      netnum  = 0
    }

    public-b = {
      tier    = "public"
      az_key  = "b"
      newbits = 8
      netnum  = 1
    }

    app-a = {
      tier    = "private"
      az_key  = "a"
      newbits = 4
      netnum  = 1
    }

    app-b = {
      tier    = "private"
      az_key  = "b"
      newbits = 4
      netnum  = 2
    }

    db-a = {
      tier    = "isolated"
      az_key  = "a"
      newbits = 8
      netnum  = 64
    }

    db-b = {
      tier    = "isolated"
      az_key  = "b"
      newbits = 8
      netnum  = 65
    }
  }

  subnets = merge(
    local.base_subnets,
    {
      for key, subnet in var.extra_isolated_subnets :
      key => {
        tier    = "isolated"
        az_key  = subnet.az_key
        newbits = 8
        netnum  = subnet.netnum
      }
    }
  )

  public_subnets = {
    for key, subnet in local.subnets :
    key => subnet
    if subnet.tier == "public"
  }

  private_subnets = {
    for key, subnet in local.subnets :
    key => subnet
    if subnet.tier == "private"
  }

  database_subnets = {
    for key, subnet in local.subnets :
    key => subnet
    if subnet.tier == "isolated"
  }

  nat_subnets = {
    for key, subnet in local.public_subnets :
    subnet.az_key => key

    if var.nat_mode == "per_az" || (
      var.nat_mode == "single" &&
      subnet.az_key == "a"
    )
  }
}