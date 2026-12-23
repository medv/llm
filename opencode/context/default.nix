rec {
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

  nix = ''
    # Nix
    - Non-string nix path literals must start with `./` (the current file's directory); bare `..` / `../../` are invalid — write `./..` / `./../../`.
  '';

  all = style + tooling + nix;
}
