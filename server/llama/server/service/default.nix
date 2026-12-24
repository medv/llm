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
          (
            with server;
            let
              image_name = "${server.image or "ghcr.io/ggml-org/llama.cpp"}";
              image_tag = "${server.tag or "server-cuda13-b13642"}";
            in
            {
              image = "${image_name}:${image_tag}";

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
            }
          )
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
)
