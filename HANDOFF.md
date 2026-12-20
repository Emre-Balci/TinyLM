# Handoff: TinyLM

This file is the entry point for whoever continues, human or Claude: keep it current, in the same commit as the work
it describes. The plan is [docs/ROADMAP.md](docs/ROADMAP.md); how to work here, [AGENTS.md](AGENTS.md).

## Resume here (state on 2026-12-20)
- The skeleton is set up; none of M0's code is written. It has:
  - CMake presets as Trader's;
  - common as the submodule `external/common` (at 0bc398a; only common-base is built);
  - `tlm-core` with the version header generated from `project()`;
  - `tlm_tests` on common's harness (2 tests);
  - the oracle's environment `ref/setup_venv.sh` (`~/.venvs/tlm-ref`);
  - the notes in `docs/`.
- **Next: M0's scalar autograd**, on a branch `task/m0-micro`, in the teaching steps of AGENTS.md: the random number
  generator first, then the tape, its operations, `backward()`, the gradient check, and the MLP of `tlm-micro`.
- Trader's `tools/transformer` (branch `task/transformer-cpp` in `/home/busrab/Repositories/Trader`, pushed, not
  merged) is a finished forward pass in C++17 on common: Tensor views and an Arena, elementwise operations and a packed
  matmul, every layer, a weights file and a KvCache. At M1, M3 and M7, decide with the user whether to bring its
  pieces over.

## Checked, and not
- Checked on 2026-12-20, on the laptop (Ubuntu 24.04, GCC 13.3, Clang 18.1):
  - `gcc-debug`, `gcc-release`, `clang-release`, `asan` and `tsan` build warning-free and pass `tlm_tests`;
  - `tidy` builds clean, and a finding planted in a test failed its build;
  - `ref/setup_venv.sh` made `~/.venvs/tlm-ref` (Python 3.12.3, torch 2.16.0+cpu, numpy 2.5.5, tiktoken 0.14.0)
    and ran again on the pinned `requirements.txt`.
- Not checked:
  - MSVC: there is no Windows here.
  - `clang-debug`: the same compiler as `asan` without sanitizers.
- The skeleton is the first commit on `main`, pushed to `origin` on 2026-12-20 at the user's request.
