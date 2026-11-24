{
  config,
  mylib,
  myvars,
  ...
}:
{
  age.secrets.user-password.file = mylib.secretFile "user-password.age";

  users.users.${myvars.identity.user}.hashedPasswordFile = config.age.secrets.user-password.path;
}
