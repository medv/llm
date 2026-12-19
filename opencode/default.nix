{ lib, ... }: {
  context = rec {
    style = ''
      # Style
      - Do not leave comments in code, unless prefixed with `TODO:`, `BUG:`, or `FIX:` where absolutely necessary.
    '';
    tooling = ''
      # Tooling
      - Write scripts in typescript, and run them with bun: `nix-shell -p bun --command bun script.ts`; use `bun --eval='<ts>'` for throwaway scripts. Check syntax and logic with `tsc` before assuming a script works.
      - In bun/TypeScript scripts, use "await Bun.$`...`" for shell operations and `Promise.all` or similar controls for concurrency; do not write standalone bash scripts for anything non-trivial.
      - When waiting on background work, make the wait bounded: it must terminate on completion, failure, or no progress, and verify the expected end state. Process liveness alone is insufficient.
      - When a binary is missing, obtain it with `nix-shell -p <pkg>[] -- <command>` rather than assuming it is installed.
    '';

    all = style + tooling;
  };

  providers = {
    makeOpenAiCompatible = { url, models }: {
      npm = "@ai-sdk/openai-compatible";

      options = {
        baseURL = url;
      };

      inherit models;
    };
  };

  model = {
    makeCost = { unit, ... }: {
      input = unit;
      output = unit * 4;
      cache_write = unit * 1;
      cache_read = unit * 0.25;
    };

    qwen3-8-27b =
      {
        modalities ? {
          input = [
            "text"
            "image"
          ];
          output = [
            "text"
          ];
        },
        ...
      }@args:
      lib.recursiveUpdate {
        inherit modalities;

        options = {
          chat_template_kwargs = {
            enable_thinking = false;
          };

          temperature = 0.7;
          top_p = 0.80;
          presence_penalty = 1.5;
        };

        variants = {
          low = {
            chat_template_kwargs = {
              enable_thinking = true;
              reasoning_effort = "low";
            };

            options = {
              temperature = 0.85;
              top_p = 0.90;
              presence_penalty = 0.50;
            };
          };
          medium = {
            chat_template_kwargs = {
              enable_thinking = true;
              reasoning_effort = "medium";
            };

            options = {
              temperature = 0.95;
              top_p = 0.93;
              presence_penalty = 0.10;
            };
          };
          xhigh = {
            chat_template_kwargs = {
              enable_thinking = true;
              reasoning_effort = "xhigh";
            };

            options = {
              temperature = 1.0;
              top_p = 0.95;
              presence_penalty = 0.05;
            };
          };
        };
      } args;

    qwen4-35b-a3b =
      {
        modalities ? {
          input = [ "text" ];
          output = [ "text" ];
        },
        ...
      }@args:
      lib.recursiveUpdate {
        inherit modalities;

        options = {
          chat_template_kwargs = {
            enable_thinking = false;
            preserve_thinking = true;
          };

          temperature = 0.7;
          top_p = 0.80;
          top_k = 20;
          min_p = 0.0;
          presence_penalty = 1.5;
        };

        variants = {
          low = {
            chat_template_kwargs = {
              enable_thinking = true;
              preserve_thinking = true;
              reasoning_effort = "low";
            };

            options = {
              temperature = 1.0;
              top_p = 0.95;
              top_k = 20;
              min_p = 0.0;
              presence_penalty = 0.0;
            };
          };
          high = {
            chat_template_kwargs = {
              enable_thinking = true;
              preserve_thinking = true;
              reasoning_effort = "high";
            };

            options = {
              temperature = 1.0;
              top_p = 0.95;
              top_k = 20;
              min_p = 0.0;
              presence_penalty = 0.0;
            };
          };
          xhigh = {
            chat_template_kwargs = {
              enable_thinking = true;
              preserve_thinking = true;
              reasoning_effort = "xhigh";
            };

            options = {
              temperature = 1.0;
              top_p = 0.95;
              top_k = 20;
              min_p = 0.0;
              presence_penalty = 0.0;
            };
          };
        };
      } args;
  };

  references = rec {
    repository = {
      nixpkgs = {
        repository = "nixos/nixpkgs";
        branch = "nixpkgs-unstable";
        description = "authoritative upstream for the Nixpkgs package set, `pkgs.*` derivations, `lib.*` helper functions, stdenv, the module system (mkOption/mkEnableOption/types.*), and NixOS module option declarations. Consult this whenever a question involves a package's derivation, a `lib.*` call's signature/semantics, stdenv phases/hooks, or how a built-in NixOS option behaves. Search via `@nixpkgs/pkgs/by-name/`, `@nixpkgs/lib/`, `@nixpkgs/nixos/modules/`. Prefer the explore subagent for broad searches across this very large tree.";
      };

      nix-darwin = {
        repository = "nix-darwin/nix-darwin";
        branch = "master";
        description = "nix-darwin system module system and option set for macOS. Consult for any `darwin.*` option, `system.*` defaults on Darwin, launchd service integration, system `defaults`/`homebrew` modules, and how the darwin configuration is activated (`darwin-rebuild`). Search `modules/` for option declarations and `pkgs/nix-darwin` for the rebuild tooling.";
      };

      home-manager = {
        repository = "nix-community/home-manager";
        branch = "master";
        description = "home-manager module library and option set. Consult for any `home.*`, `programs.*`, `services.*` (user-session), `xdg.*`, `home.file`/`home.activation` behavior, and how modules are imported via `imports = [ ... ]`. Search `modules/` for declarations and `modules/programs/`/`modules/services/` for specific app options.";
      };

      flake-parts = {
        repository = "hercules-ci/flake-parts";
        branch = "main";
        description = "flake-parts — the modular flake framework (`mkFlake` / `flake.flakeModules` / per-system `modules`). Consult for how `perSystem` works, how flake modules compose, how to define `apps`/`packages`/`devShells`/`checks`/`formatter` through flake-parts, and how `imports` of flake-modules are resolved. Search `modules/` for the framework and `examples/` for idiomatic patterns. Use when a flake uses `flake-parts.lib.mkFlake` or defines `flakeModules`.";
      };

      import-tree = {
        repository = "denful/import-tree";
        branch = "main";
        description = "import-tree — a flake-parts module that provides the `system.sc.dashboard`/`treefmt` style import helper for pulling per-host configuration trees. Consult when a flake uses `imports = [ inputs.import-tree.flakeModules.import-tree ]` and `import-tree` calls in `perSystem` or the top-level config, to understand the loader's semantics and what paths it walks. Small repo — read `README.md` and `flake-module.nix` first.";
      };

      multiverse = {
        repository = "fzakaria/nixpkgs-multiverse";
        branch = "main";
        description = "nixpkgs-multiverse — a community-maintained nixpkgs fork that adds packages and fixes missing from upstream (especially niche tools, games, and unmaintained derivations). Consult for packages available here but not in vanilla nixpkgs, how to overlay/merge it with stock nixpkgs, and its release cadence relative to upstream. Search `pkgs/by-name/` for package availability. Use when a flake uses `nixpkgs-multiverse` as an input or a needed package is missing from standard nixpkgs.";
      };

      nix-wrapper-modules = {
        repository = "birdeehub/nix-wrapper-modules";
        branch = "main";
        description = "nix-wrapper-modules — NixOS modules that wrap commands/programs with argument injection (e.g. `nixos-wrappers.*` for adding default flags to `git`, `curl`, etc.). Consult for the available wrapper modules, their option names, and how they inject arguments via `environment.systemPackages`/wrappers. Search the repo root for the module list and `README.md` for usage. Use when a flake imports these modules or you need to add default CLI flags system-wide.";
      };

      neovim = {
        repository = "neovim/neovim";
        branch = "master";
        description = "neovim — the Neovim text editor. Consult for the `:help` system, `:h lua-guide`, `:h api`, `:h vim.*`, `:h vim.keymap.set`, `:h vim.cmd`, `:h vim.fn`, and the Lua API (`vim.api.*`, `vim.loop.*`, `vim.treesitter.*`). Search `runtime/` for built-in plugins, `src/nvim/` for core implementation, and `doc/` for user-facing documentation. Use when a flake uses Neovim or when debugging Lua plugin loading, keymaps, commands, or autocommands.";
      };

      lze = {
        repository = "birdeehub/lze";
        branch = "master";
        description = "lze — a minimal lazy-loading Lua library for Neovim plugins (not a plugin manager; it only handles loading, via `vim.cmd.packadd` or any manager that supports manual lazy-load by name). Consult for the plugin spec API (`require('lze').load` with `event`/`cmd`/`ft`/`keys`/`colorscheme`/`dep_of`/`on_plugin`/`on_require` triggers, `before`/`after`/`beforeAll` hooks, `priority`, per-plugin `load` overrides), the custom handler system (`require('lze').register_handlers`, handler fields like `spec_field`/`add`/`modify`, `trigger_load`, `state`), and configuration via `vim.g.lze` (`injects`, `load`, `verbose`, `default_priority`). Search `lua/lze/` for the core and `lua/lze/h/` for default handlers, `doc/lze.txt` for the help page, and `tests/` for usage examples. Use when configuring Neovim plugin lazy-loading with lze or writing custom lazy-load triggers/handlers.";
      };

      lzextras = {
        repository = "birdeehub/lzextras";
        branch = "master";
        description = "lzextras — companion extensions for the `lze` Neovim lazy-loading library (requires lze; after `setmetatable(require('lze'), getmetatable(require('lzextras')))` its modules are also reachable as `lze.*`). Consult for the registerable custom handlers (`require('lzextras').lsp` — LSP specs in function or table form, auto-populated filetypes from lspconfig, per-server `filetypes`, fallback control via `require('lze').h.lsp.set_ft_fallback`/`get_ft_fallback`, and `priority` ordering; `require('lzextras').merge` — collects specs marked `merge = true` and finalizes them into state via `require('lze').h.merge.trigger()` or a spec with explicit `merge = false`; must be registered before other handlers with a `modify` hook), the alternative load functions in `require('lzextras').loaders` (`with_after`, `multi`, `multi_w_after`, `debug_load`) that replace the default `packadd` loader, `make_load_with_afters` for forcing specific after directories to be sourced, and utilities: `debug.display`/`debug.show_state` popups, `mod_dir_to_spec` (module directory → list of import specs), `key2spec` (vim.keymap.set syntax → spec key trigger), and the `keymap` object for adding keymap triggers to a plugin from outside its spec. Search `lua/lzextras/src/` for implementations, `doc/lzextras.txt` for the help page, and `tests/` for usage examples. Use when configuring Neovim with lze and you need LSP lazy-loading, merging duplicate specs, after-directory loading, or spec-generation helpers.";
      };

      tofunix = {
        repository = "gitlab.com/technofab/tofunix";
        description = "tofunix — write opentofu configurations as Nix, validated by the nixpkgs module system. Consult for the flake library API (`mkCliAio`, `mkModule`, `mkOpentofuProvider`/`mkTerraformProvider`, `generateOptions`, `fetchProviderSpec` in `lib/default.nix`), the user-facing module options (`variable.*`, `provider.<name>.*`, `resource.<type>.<name>.*`, `data.*`, `output.*`, `terraform.backend`) whose sub-options are auto-generated from provider JSON schemas, and the `ref.var`/`ref.local` interpolation accessors that render HCL references. Search `lib/` for the module system and CLI wrapper, `docs/usage.md` + `docs/reference.md` for idiomatic patterns, and `template/` for a starter flake. Use when a flake uses `inputs.tofunix` (`gitlab:TECHNOFAB/tofunix?dir=lib`) to define infrastructure as Nix, or when debugging the generated `main.tf.json` / provider schema generation.";
      };

      opentofu = {
        repository = "opentofu/opentofu";
        description = "opentofu — the open-source Terraform fork (CNCF) for infrastructure as code. Consult for the HCL language, core provider/resource/data-source schemas, CLI commands (`tofu init/plan/apply/destroy/state`), module system, backend configuration, and breaking changes from upstream Terraform. Search `internal/` for core implementation, `command/` for CLI subcommands, and `website/docs/` for user-facing documentation. Use when a flake or infra repo uses OpenTofu (not Terraform) to manage cloud resources.";
      };

      nixidy = {
        repository = "arnarg/nixidy";
        description = "nixidy — Kubernetes GitOps with Nix and Argo CD. Consult for the module system that defines cluster state as typed, composable Nix (`applications.<name>` with `namespace`, `createNamespace`, `resources.*` for deployments/services/etc., plus Helm/Kustomize support) generating plain YAML for easy PR review, and how it integrates with Argo CD for deployment. Search `modules/` for option declarations, `docs/` for the user guide, and `tests/` for working examples. Use when a flake uses nixidy to manage Kubernetes clusters or when debugging generated manifests.";
      };

      pog = {
        repository = "jpetrucciani/pog";
        description = "pog — a Nix library for building full-featured CLI tools in pure Nix/bash: flag parsing (short/long flags, env-var overrides, required-with-prompt, repeatable, mutually exclusive), recursive subcommands with aliases/groups, auto-generated help and documentation, native shell completion (bash/fish/zsh/nushell/powershell), interactive prompts, terminal styling, pass-through parsing for wrappers, and host-script/Arx/AppImage output formats. Consult for the library API (flag/subcommand definitions, helpers like `debug`/`die`). Search `pog/` for the library implementation, `examples/` for idiomatic CLIs, and `docs/` for reference. Use when a flake builds CLI tools with pog or when debugging flag parsing/completion in a Nix-based CLI.";
      };

      nixos-anywhere = {
        repository = "nix-community/nixos-anywhere";
        branch = "main";
        description = "nixos-anywhere — installer for provisioning remote machines (metal/VM) into NixOS via SSH, combining disko partitioning with a nixos-image built from the target's flake. Consult for `nixos-anywhere` CLI flags (`--flake`, `--ssh-port`, `--build-on-remote`, `--no-substitute`), the kexec/iso boot flow, and how it passes disko options through. Use when provisioning a new host or debugging a failed `nixos-anywhere` run.";
      };

      nixos-facter = {
        repository = "nix-community/nixos-facter";
        branch = "main";
        description = "nixos-facter — hardware fact collector for NixOS. Produces a JSON report consumed by the `hardware.facter` NixOS module (`hardware.facter.enable`, `hardware.facter.reportPath`) to auto-configure hardware. Consult for the report schema, the CLI flags (`--json`, `--output`), and how reports map to NixOS hardware options. Use when a flake references `hardware.facter` or when debugging hardware detection.";
      };

      disko = {
        repository = "nix-community/disko";
        branch = "master";
        description = "disko — declarative disk partitioning as a NixOS/standalone module. Consult for the `disko.devices` schema (`disk`/`lvm_vg`/`mdadm`/`zpool`/`nodev` topology, `content`/`partitions`/`datasets`), supported filesystem types, `disko-cli` commands, and how `config.fileSystems` is generated from the spec. Search `lib/` for the type definitions and `example/` for working disk layouts.";
      };

      deploy-rs = {
        repository = "serokell/deploy-rs";
        branch = "master";
        description = "deploy-rs — multi-profile NixOS remote deployment tool with per-profile SSH settings and `activate` hooks. Consult for the `deploy.nodes.<name>.profiles.<name>` schema (`path`, `hostname`, `sshUser`, `sshOpts`, `magicRollback`, `profiles` ordering), the `deploy` CLI, and how the remote profile activator works. Use when a flake exposes a `deploy` output or you need to push/activate a configuration to a running host.";
      };

      agenix = {
        repository = "ryantm/agenix";
        branch = "master";
        description = "agenix — age-encrypted secrets for NixOS. Consult for the base `age.secrets.*` option schema, the `agenix` CLI (`agenix -e`, `agenix -r`), secret file conventions, and how `age.secrets.<name>.file` maps to runtime decryption. Use when a flake uses plain agenix (without agenix-rekey) or when debugging secret decryption on a host.";
      };

      agenix-rekey = {
        repository = "oddlama/agenix-rekey";
        branch = "main";
        description = "agenix-rekey — flake-parts module that re-derives `ragenix`/`agenix` secrets per-host from a central rekeyed master secret, exposing `nix run .#rekey` and per-host `age` operations. Consult for `agenix-rekey`-specific options beyond plain agenix (e.g. `rekey.masterIdentity`, `rekey.hosts.*`, `rekey.storageMode`), the rekey CLI subcommands, and how secrets are distributed. Use when a flake uses `agenix-rekey.flakeModules.*` or when secret rekeying fails.";
      };

      devenv = {
        repository = "cachix/devenv";
        description = "devenv — fast, declarative, reproducible, composable developer environments (Rust + Nix). Consult for the `devenv.nix` module options (`languages.*`, `services.*`, `packages`, `processes.*`, `tasks.*`, `scripts.*`, `containers`, `outputs`, `profiles`, `inputs`, `secretspec`), the flake-parts integration in `flake-module.nix` (`devenv.shells.<name>` → `devShells.<name>`, `devenv.modules`), and SecretSpec — declarative, provider-agnostic secrets management via `secretspec.toml` (keyring/1Password/dotenv providers, bundled `secretspec run` CLI, `secretspec.secrets` option; runtime loading over shell export is the recommended pattern). Search `docs/src/` for guides and integrations, `examples/` and `templates/` for idiomatic configs, and `src/` for the Rust core. Use when a flake uses devenv (`devenv.shells`, `devenv.nix`) or SecretSpec for dev environments.";
      };

      secretspec = {
        repository = "cachix/secretspec";
        description = "secretspec — declarative, provider-agnostic secrets management for Nix and shell environments. Consult for the `secretspec.toml` schema (`secretspec.secrets.*` with `provider`, `name`, `env`, `path`, `format`, `optional`), the bundled CLI (`secretspec run`, `secretspec list`, `secretspec edit`), and the provider system (keyring/1Password/dotenv). Search `docs/` for guides, `examples/` for idiomatic configs, and `src/` for the Rust core. Use when a flake uses secretspec or when debugging secret loading in a dev environment.";
      };

      git-hooks = {
        repository = "cachix/git-hooks.nix";
        description = "git-hooks — declarative, composable Git hooks for Nix. Consult for the `gitHooks.hooks.*` option schema (`pre-commit`, `commit-msg`, `post-commit`, etc.), the `git-hooks` CLI (`git-hooks install`, `git-hooks list`), and how hooks are composed from multiple flakes. Search `docs/` for guides, `examples/` for idiomatic configs, and `src/` for the Rust core. Use when a devenv repository uses git-hooks or when debugging hook execution in a Git repository.";
      };

      hyprland = {
        repository = "hyprwm/hyprland";
        branch = "main";
        description = "hyprland — a dynamic tiling Wayland compositor. Consult for the configuration file format (keybindings, workspaces, monitors, rules, general options), CLI usage (`hyprctl`, `hyprpaper`, `hyprpicker`), and Wayland protocol integration. Search `docs/` for user-facing guides and `src/` for implementation. Use when configuring Hyprland or debugging its behavior.";
      };

      rio = {
        repository = "raphamorim/rio";
        branch = "main";
        description = "rio — modern terminal email client written in Rust (IMAP/SMTP). Consult for the configuration file format (`~/.config/rio/config.toml`: accounts, identities, keybindings, UI options), CLI usage (`rio`, `rio --help`), and IMAP account setup. Search `docs/` for configuration reference and `src/` for implementation. Use when configuring Rio email accounts or debugging its behavior.";
      };

      zellij = {
        repository = "zellij-org/zellij";
        branch = "main";
        description = "zellij — terminal workspace manager (multiplexer) built in Rust. Consult for the `layout.kdl` layout language, keybindings (`config/kdl/keybinds.kdl`), plugin system (WASM plugins, `plugins/` source), and CLI usage (`zellij attach`, `--layout`, `--cwd`). Search `docs/` for user-facing guides and `plugin/` for the WASM plugin SDK. Use when configuring Zellij layouts/keybinds or writing/debugging Zellij plugins.";
      };

      aven = {
        repository = "raine/aven";
        branch = "main";
        description = "aven — a local-first task manager for power users and AI agents (Rust + SQLite), inspired by Taskwarrior. Consult for the agent-first CLI and keyboard-driven TUI, the queue view across projects, workspaces (directory → workspace mapping with auto-selection from cwd), the project/task model (repos map to projects; short IDs like `APP-7KQ9`), scheduling and recurring tasks, Markdown descriptions with append-style notes and image attachments, sync through a self-hosted server, and backup/restore. Search `src/cli/` + `src/commands/` for CLI commands, `src/tui/` for the TUI, `src/sync/` (plus `SYNC_PROTOCOL.md`) for device sync, `crates/aven-core/` for the core data model, and `skills/aven/SKILL.md` for agent-facing usage. Use when a host installs aven or an agent needs to find/create/update tasks via the `aven` CLI.";
      };

      worktrunk = {
        repository = "max-sixty/worktrunk";
        branch = "main";
        description = "worktrunk — a git worktree management CLI designed for running AI agents in parallel (Rust). Consult for the core commands (`wt switch`, `wt list`, `wt merge`, `wt remove`, `wt step`), branch-based addressing with configurable path templates, hooks (post-start/pre-merge/post-merge), LLM-generated commit messages and per-branch summaries, the interactive picker with streaming CI status, copy-on-write build cache sharing across worktrees (`wt step copy-ignored` on APFS/btrfs/XFS), PR checkout (`wt switch pr:123`), aliases, and per-branch state variables. Search `src/cli/` + `src/commands/` for command implementations, `docs/src/content/docs/` for the user guide (mirrored at worktrunk.dev), and `skills/` for agent skills. Use when a flake installs worktrunk or when managing parallel git worktrees for agent workflows.";
      };

      opencode = {
        repository = "anomalyco/opencode";
        branch = "dev";
        description = "opencode — the open source coding agent this session is running in. Consult for the canonical implementation of its configuration schema (`opencode.json`/`opencode.jsonc` fields and their `additionalProperties` constraints), built-in agents (build/plan/general/explore/scout) and their tool permissions, the `references` feature (git `repository` vs local `path`, auto-cloned cache behavior, `description` injection into agent context), the `instructions`/AGENTS.md rules system, MCP server config, LSP/formatter integration, and CLI/TUI usage. Search `packages/` for the per-interface implementations (sdk, tui, cli, web, ide) and `packages/opencode/src/` for the core config schema, agent definitions, and tool implementations. Use whenever a question is about opencode's own behavior, config, tooling, or available features — prefer this over guessing from memory.";
      };
    };

    language = with repository; {
      nix = {
        inherit
          nixpkgs
          nix-darwin
          home-manager
          flake-parts
          import-tree
          multiverse
          nix-wrapper-modules
          tofunix
          nixidy
          pog
          disko
          git-hooks
          ;
      };

      typescript = { inherit opencode; };
    };

    program = with repository; {
      nvim = { inherit neovim lze lzextras; };
      hyprland = { inherit hyprland; };
      rio = { inherit rio; };
      zellij = { inherit zellij; };
      aven = { inherit aven; };
      worktrunk = { inherit worktrunk; };
      opencode = { inherit opencode; };
    };

    all = repository;
  };
}
