{
  enable ? true,
  server,
  model,
  cmd ? [ ],
  ...
}:
(
  { lib, pkgs, ... }:
  let
    llama-cpp = import ./package.nix { inherit pkgs; };

    fetchHuggingFace =
      { file, hash, ... }:
      pkgs.fetchurl {
        url = "https://huggingface.co/${model.huggingface.owner}/${model.huggingface.name}/resolve/${model.huggingface.rev}/${file}";
        inherit hash;
      };

    modelFile = fetchHuggingFace model.huggingface;
    engramFile = fetchHuggingFace model.engram;

    log = "$HOME/Library/Logs/llama-${model.name}.log";
  in
  {
    launchd.agents."llama-${model.name}" = {
      domain = "user";
      Disabled = !enable;

      ProgramArguments = [
        "${llama-cpp}/llama-server"
        "--alias"
        model.name
        "-m"
        modelFile
        "--ple"
        engramFile
        "-c"
        "${model.context}"
        "--host"
        server.host
        "--port"
        "${server.port}"
      ]
      ++ model.cmd
      ++ cmd;

      KeepAlive.SuccessfulExit = false;
      ProcessType = "Interactive";

      StandardOutPath = log;
      StandardErrorPath = log;
    };
  }
)
