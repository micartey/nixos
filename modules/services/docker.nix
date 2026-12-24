{
  profiles = [ "default" ];

  virtualisation.docker = {
    enable = true;

    rootless = {
      enable = true;
      setSocketVariable = true;

      daemon.settings = {
        # Tailnet resolver first: some networks drop UDP 53 to public resolvers.
        dns = [
          "100.72.132.37"
          "1.1.1.1"
          "8.8.8.8"
        ];
      };
    };
  };
}
