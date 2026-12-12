{ ... }:

{
  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."litfill" = {
    isNormalUser = true;
    description = "LitFill";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };
}
