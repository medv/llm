{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      system = "x86_64-linux";

      pkgs = import nixpkgs {
        inherit system;

        config = {
          allowUnfree = true;
        };
      };

    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          nixd
          statix
          deadnix
          nixfmt
        ];
      };

      lib = {
        gpu = {
          nvidia = {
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
          };
        };

        server = {
          llama = {
            model = {
              "qwen3.8-27b" = {
                cmd = [
                  # performance
                  "-b"
                  "4096"
                  "-ub"
                  "2048"
                  "-ngl"
                  "99"
                  "-fa"
                  "on"
                  "--poll" # BUG: https://github.com/ggml-org/llama.cpp/discussions/22238#discussioncomment-17391613
                  "0"
                  "--cache-type-k"
                  "q8_0"
                  "--cache-type-v"
                  "q8_0"
                  "-np"
                  "1"

                  # system ram
                  "--cache-ram"
                  "12288"

                  # speculative decoding
                  "--spec-type"
                  "draft-mtp"
                  "--spec-draft-n-max"
                  "4"
                  "--spec-draft-n-min"
                  "1"

                  # qwen
                  "--temp"
                  "1.0"
                  "--top-p"
                  "0.95"
                  "--top-k"
                  "20"
                  "--min-p"
                  "0.0"
                  "--presence-penalty"
                  "0.0"
                  "--repeat-penalty"
                  "1.0"

                  # multimodality
                  "--no-mmproj"
                ];
              };

              "qwen4-35b-a3b" = {
                cmd = [
                  # performance
                  "-b"
                  "4096"
                  "-ub"
                  "2048"
                  "-ngl"
                  "99"
                  "-ncmoe"
                  "39"
                  "-lm"
                  "mlock"
                  "--cache-type-k"
                  "q8_0"
                  "--cache-type-v"
                  "q8_0"
                  "-ctkd"
                  "q8_0"
                  "-ctvd"
                  "q8_0"
                  "-fa"
                  "on"
                  "--poll" # BUG: https://github.com/ggml-org/llama.cpp/discussions/22238#discussioncomment-17391613
                  "0"
                  "-np"
                  "1"

                  # speculative decoding
                  "--spec-type"
                  "draft-mtp"
                  "--spec-draft-n-max"
                  "6"
                  "--spec-draft-n-min"
                  "1"
                  "--spec-draft-n-ubatch"
                  "1024"
                  "--threads"
                  "8"
                  "--jinja"

                  # reasoning
                  "--reasoning"
                  "on"
                  "--reasoning-preserve"

                  # qwen reasoning
                  "--reasoning-format"
                  "deepseek"

                  # qwen
                  "--temp"
                  "1.0"
                  "--top-p"
                  "0.95"
                  "--top-k"
                  "20"
                  "--min-p"
                  "0.0"
                  "--presence-penalty"
                  "0.0"
                  "--repeat-penalty"
                  "1.0"

                  # multimodality
                  "--no-mmproj"
                ];
              };
            };

            gpu = {
              dual = {
                tensor_split = {
                  cmd = [
                    "-sm"
                    "tensor"
                    "-ts"
                    "0.5,0.5"
                  ];
                };
              };
            };

            service =
              {
                enable ? true,
                server,
                model,
                template ? { },
                cmd ? [ ],
                ...
              }:
              (
                { lib, pkgs, ... }:
                let
                  template_src = if template ? src then template.src |> pkgs.fetchFromHuggingFace else null;

                in
                {
                  networking.firewall.allowedTCPPorts = [
                    (server.port |> lib.toInt)
                  ];

                  virtualisation.oci-containers = {
                    backend = "docker";

                    containers = {
                      "llama-${model.name |> lib.strings.sanitizeDerivationName}" =
                        (with server; {
                          image = "${image}:${tag}";

                          autoStart = enable;

                          ports = [
                            "${port}:${port}"
                          ];

                          environment = {
                            LLAMA_CACHE = "/cache";
                          };

                          devices = [
                            "nvidia.com/gpu=all"
                          ];
                        })
                        // (with template; {
                          volumes = [
                            "/var/cache/llama-cpp:/cache"
                          ]
                          ++ (lib.lists.optionals (!isNull template_src) [
                            "${template_src}/${file.name}:${mount.path}:ro"
                          ]);

                        })
                        // {
                          cmd =
                            (with model; [
                              "--alias"
                              "${name}"

                              "-c"
                              "${context |> toString}"

                            ])
                            ++ (with model.huggingface.repository; [
                              "-hf"
                              "${owner}/${name}:${tag}"
                            ])
                            ++ (with server; [
                              "--host"
                              "${host}"
                              "--port"
                              "${port}"
                            ])
                            ++ cmd;
                        };
                    };
                  };
                }
              );
          };
        };
      };
    };
}
