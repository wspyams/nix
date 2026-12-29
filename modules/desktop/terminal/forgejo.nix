{
  config,
  mylib,
  myvars,
  ...
}:
{
  age.secrets.forgejo-token = {
    file = mylib.secretFile "forgejo-token.age";
    owner = myvars.identity.user;
    mode = "0400";
  };

  environment.etc."gitconfig".text = ''
    [credential "${myvars.private.forgejo}"]
        helper = "!printf \"username=x-access-token\\npassword=$(cat ${config.age.secrets.forgejo-token.path})\\n\""
  '';
}
