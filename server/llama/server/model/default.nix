let
  # Base Qwen4-35B-A3B cmd (shared by the plain and q6kxl variants
  # below). Parameterised because -ncmoe does not override: each
  # occurrence appends CPU tensor overrides, so a second -ncmoe
  # unions with the first instead of replacing it (verified against
  # llama.cpp common/arg.cpp: llm_add_n_cpu_ffn_overrides push_backs).
  # Each variant must therefore emit exactly one -ncmoe / -lm pair.
  qwen4Cmd =
    {
      ncmoe,
      loadMode,
      specDraftNMax,
    }:
    [
      # performance
      "-b"
      "4096"
      "-ub"
      "2048"
      "-ngl"
      "99"
      "-ncmoe"
      "${toString ncmoe}"
      "-lm"
      loadMode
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
      "${toString specDraftNMax}"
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

  qwen4Apple = {
    name = "qwen4-35b-a3b";

    huggingface = {
      owner = "unsloth";
      name = "Qwen4-35B-A3B-GGUF";
      rev = "3260a77d6f04ad2a5b227b1915b6a1d148140fad";
    };

    engram = {
      file = "engram/Qwen4-35B-A3B-engram-IQ4_NL.gguf_file";
      hash = "sha256-2nQEZq3GykUQa3uxYSpvR748AHk2S+OCwpmqABKHuis=";
    };

    cmd = [
      "-ngl"
      "999"
      "-fa"
      "on"
      "--jinja"
      "-np"
      "1"
      "-ot"
      "per_layer_token_embd=CPU"
      "--spec-type"
      "draft-mtp"
      "--spec-draft-n-max"
      "2"
      "--no-mmproj"
      "--temp"
      "1.0"
      "--top-p"
      "0.95"
      "--top-k"
      "20"
      "--min-p"
      "0.0"
    ];
  };
in
{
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

  "muse-glimmer-1.5-30b" = {
    cmd = [
      "-b"
      "4096"
      "-ub"
      "2048"
      "-ctk"
      "q8_0"
      "-ctv"
      "q8_0"
      "-ctkd"
      "q8_0"
      "-ctvd"
      "q8_0"
      "-fa"
      "on"
      "-np"
      "1"
      "--no-mmproj"
      "--jinja"
      "--spec-draft-hf"
      "unsloth/Muse-Glimmer-1.5-30B-GGUF:Q8_0"
      "--spec-type"
      "draft-dflash"
      "--spec-draft-n-max"
      "15"
    ];
  };

  "qwen4-35b-a3b" = {
    cmd = qwen4Cmd {
      ncmoe = 39;
      loadMode = "mlock";
      specDraftNMax = 6;
    };
  };

  # UD-Q6_K_XL tuned for a single 24 GiB GPU (swept on smdu-server-2,
  # 2026-12-23, realistic agentic prompts): -ncmoe 16 (VRAM floor at
  # 262k ctx: 23.9 GiB; -ncmoe 15 OOMs on MTP draft KV) and MTP
  # n-max 2 (acceptance 0.46-0.67 on real text; n-max 6 drops to
  # 0.25). ~64 decode / ~1280 prefill t/s on the sweep-2 rig.
  "qwen4-35b-a3b-q6kxl" = {
    cmd = qwen4Cmd {
      ncmoe = 16;
      loadMode = "mmap";
      specDraftNMax = 2;
    };
  };

  "qwen4-35b-a3b-apple-iq4xs" = qwen4Apple // {
    context = 131072;

    huggingface = qwen4Apple.huggingface // {
      file = "UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf";
      hash = "sha256-msHW0gdlavRXVx96zQaJbwrxpxxAzRTqHJnSwdK9GDI=";
    };
  };

  "qwen4-35b-a3b-apple-iq3xxs" = qwen4Apple // {
    context = 245760;

    huggingface = qwen4Apple.huggingface // {
      file = "UD-IQ3_XXS/Qwen4-35B-A3B-UD-IQ3_XXS-00001-of-00002.gguf";
      hash = "sha256-uvg2xnndHrO0qRlIpw6ap8p85PUZUIP55GtgtsDNnzA=";
    };
  };

  "qwen4-35b-a3b-apple-q4kxl" = qwen4Apple // {
    context = 40960;

    huggingface = qwen4Apple.huggingface // {
      file = "UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf";
      hash = "sha256-339pnbkvSVDsggyJkl60DZEupqTD8DiGELN//oqUIeY=";
    };
  };
}
