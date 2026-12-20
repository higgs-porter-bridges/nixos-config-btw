{ den, ... }:

{
  den.aspects.profile-dev.includes = with den.aspects; [
    ai
    development-tools
    git
    neovim
  ];
}
