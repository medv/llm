{ ... }: {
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
}
