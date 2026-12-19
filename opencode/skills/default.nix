{
  sweep = ''
    ---
    name: sweep
    description: Sweep a model server on a LAN NixOS machine — ssh in, stop the declared service, iterate pinned docker containers on the declared port, benchmark decode/prefill with real requests, log every finding. Use when asked to sweep, tune, or benchmark a model on a machine.
    ---

    # sweep <machine> <model>

    Access: `deploy.nodes.<machine>` in the machine's flake — hostname, sshUser, sshOpts (agent key). Host work is single ssh commands; many short visible steps beat one long silent script.

    ## 0 prep
    - Read the declared service first (`llm.lib.server.llama.service` in the machine config): image tag, model repo + rev, flags, port. The sweep starts from that config.
    - Record hardware: `nvidia-smi` (GPU, VRAM per card, power limit), RAM, disk free.
    - Stop the declared unit; verify the declared port free and VRAM idle before the first container.
    - Log: append-only `<MACHINE>-SWEEP.md` + raw `LOG.md` in the working repo; header line with date, machine, hardware, image tag, model repo@rev, template hash, opencode version.

    ## 1 iterate
    - One test container at a time on the declared port; name it `tweak-*`, prune all `tweak-*` before each launch.
    - `docker run -d --restart unless-stopped --device nvidia.com/gpu=all -p <port>:<port> -v /var/cache/llama-cpp:/cache <image> <flags>`; text-only sweeps keep `--no-mmproj` (recent builds auto-load it, ~0.9 GiB, spurious OOMs).
    - Pin image by build tag and model by rev/snapshot path — never floating tags; the chat template is a comparison axis, keep it constant. Record all three in the log.
    - Oddity → `RestartCount` + log tail first; most "hangs" are crash loops.
    - Verify every frontier point with a real request before it counts: arithmetic (count 1..500, one per line) and long-context retrieval (fixed ~15k prompt, exact answer). Loads ≠ works.
    - Long-context probes: opencode `-f` files truncate at 50KB each — stack files; verify real token counts from server logs, never byte estimates.
    - ctx change → update the consuming opencode provider `limit.context` for that endpoint to track the server's `-c` with a small margin (ctx − 1000).

    ## 2 measure
    - Decode + prefill t/s from `docker logs <c> | grep 'eval time'`; per-GPU VRAM plus swap in/out and MemAvailable around the run.
    - Prefix caching: repeated identical prompts re-evaluate only the delta — prefill numbers need nonce-unique prompts or they measure cache hits.
    - Run benchmark/verify requests with a liveness precheck, a timeout, and one retry after restart — a bare `opencode run` hangs indefinitely if the server dies mid-request.
    - Stability gate per config: 30 s idle, RestartCount == 0, zero OOM / abort / CUDA error / offload-to-CPU warning lines.
    - Log every non-minor conclusion immediately, one line `[date] LABEL: finding + numbers`; never batch at session end — the log is the feedback loop.

    ## 3 decide
    - Present a results table (config | decode t/s | prefill t/s | VRAM | verdict) and ask the user for the winner.
    - Quality first when quants differ: auto-graded battery (arithmetic chains, code trace, exact-output JSON, long-context contradiction; 2–3 repeats per item, majority vote over ≥3 — no eyeballing). If no delta survives replication, rank by highest quant that loads → decode t/s → VRAM headroom.
    - Hand off to `bake` with the winning flag list written verbatim.
  '';

  bake = ''
    ---
    name: bake
    description: Bake a winning model server config into a machine's NixOS configuration — write it via the llama service module, clean up sweep artifacts, deploy with deploy-rs, verify live. Use after a sweep decides a winner, or when asked to bake or deploy a model config on a machine.
    ---

    # bake <machine> <model>

    Input: the winning flag list (from `sweep`'s handoff or user-provided). Access as in `sweep`.

    ## 1 write
    - Machine's flake: declare via `llm.lib.server.llama.service` — image/tag, port, model name + context; cmd = `llm.lib.server.llama.model.<model>.cmd` (plus gpu pieces) extended with the sweep flags.
    - New standardized model → add its `cmd` to this lib first; the machine references it, never inlines it.
    - ctx or sampling change → update every consuming opencode provider entry (they may live in more than one file); `limit.context` tracks the server's `-c` with a small margin (ctx − 1000).
    - Pre-deploy: `nix eval` the rendered container cmd — must match the benched flags exactly.

    ## 2 clean up
    - Remove every `tweak-*` container; verify the declared port free and VRAM idle. Never deploy while a test container holds the port — the unit crash-loops on bind and magic-rolls-back.
    - Prune images nothing references; keep the winning model blobs plus one rollback pair (previous image + previous quant) on disk.

    ## 3 deploy + verify
    - `deploy .#<machine>` from the machine's flake.
    - Verify: unit active with NRestarts=0, /health ok — but /health alone proves nothing; real requests: arithmetic, long-context retrieval, one tool-call round-trip (vision ground-truth if the modality is on). `/props` reports the requested n_ctx; `docker inspect` cmd matches the eval'd config.
    - Log a FINAL entry: deployed rev, flags, numbers, rollback path.
  '';
}
