{ den, ... }:

{
  den.aspects.tx = {
    includes = [
      den.batteries.primary-user
    ];

    user.initialPassword = "changeme";
  };
}
