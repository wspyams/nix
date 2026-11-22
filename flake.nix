{
  description = "yamil's NixOS";

  # The pins are in .tack (tack), so there are no inputs here.
  outputs = { self }: import ./outputs { inherit self; };
}
