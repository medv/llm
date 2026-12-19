{ ... }: {
  drivers = (
    {
      performance,
      ...
    }:
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      nixpkgs.config.allowUnfree = true;

      services.xserver.videoDrivers = [ "nvidia" ];

      hardware = {
        graphics.enable = true;

        nvidia = {
          package = config.boot.kernelPackages.nvidiaPackages.stable;
          open = true;
          modesetting.enable = false;
          nvidiaPersistenced = true;
          nvidiaSettings = false;
        };

        nvidia-container-toolkit = {
          enable = true;
          mount-nvidia-executables = true;
        };
      };

      virtualisation.docker = {
        enable = true;
        daemon.settings.features.cdi = true;
      };

      environment.systemPackages = with pkgs; [
        nvidia-container-toolkit
        nvtopPackages.nvidia
      ];

      systemd = {
        services = {
          nvidia-persistenced = {
            after = [
              "systemd-udev-settle.service"
            ];

            unitConfig = {
              ConditionPathExists = "/dev/nvidia0";
            };
          };

          nvidia-gpu-powerlimit = {
            description = "Set NVIDIA GPU power limit";

            requires = [
              "nvidia-persistenced.service"
            ];

            after = [
              "nvidia-persistenced.service"
              "systemd-udev-settle.service"
            ];

            wantedBy = [
              "multi-user.target"
            ];

            unitConfig = {
              ConditionPathExists = "/dev/nvidia0";
            };

            serviceConfig = {
              Type = "oneshot";

              RemainAfterExit = true;

              ExecStart = [
                "${config.hardware.nvidia.package.bin}/bin/nvidia-smi -pl ${lib.toString performance.power_limit}"
              ];
            };
          };
        };
      };
    }
  );
}
