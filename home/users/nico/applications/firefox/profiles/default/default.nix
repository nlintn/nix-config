{
  ...
}@args:

{
  isDefault = true;
  search = {
    default = "google";
    privateDefault = "ddg";
    force = true;
  };
  storeId = "f66680ba";

  extensions = import ./extensions.nix args;

  settings = import ./config.nix args;

  handlers = import ./handlers.nix args;

  userChrome = import ./userChrome.nix args;

  userContent = import ./userContent.nix args;
}
