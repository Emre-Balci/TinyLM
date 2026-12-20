# tinylm — notes for coding agents

These notes are for every agent working on this repository (Claude Code, OpenCode, Codex, …). `CLAUDE.md` only
imports this file, so put shared instructions here, not there.

TinyLM builds a language model from zero in C++17 and specializes in small transformers, trained for one task and run
offline on small hardware: the library `tlm-core`, the command-line tools `tlm-*` (from M0 on) and the Python test
oracle `ref/`. It is built on the library common, the submodule `external/common`. The plan is
[docs/ROADMAP.md](docs/ROADMAP.md), the state [HANDOFF.md](HANDOFF.md).

## A learning project: how each step goes
The user's goal is to learn how each part is built, step by step; writing the code quickly is not the goal.
1. The concept and its math in plain words, with the tensor shapes.
2. A prediction or a piece of code for the user to try, where that helps.
3. The code, written or reviewed together.
4. The test that proves the step, run in the test suite.

Each milestone ends with a stop: the next one starts when the user says so. Keep the notes as you go:
- `docs/LOG.md`: what each step taught, its shapes, what went wrong and how it was fixed;
- `docs/TUTORIAL.md`: a section for every step, how and why, as a tutorial;
- `docs/RESULTS.md`: the numbers of each milestone, with the machine and how they were measured;
- `docs/ROADMAP.md`: tick a milestone when its "done when" holds.

`HANDOFF.md` is the state for whoever resumes: keep it current, in the same commit as the work it describes.

## Rules
The code follows common's rules: read `external/common/AGENTS.md` ("Non-negotiable rules" and "Rules learned building
common") before changing anything. In short: no exceptions, RTTI or heap in `include/` and `src/`; `noexcept`
everywhere; `Status`/`Result`; bounded loops; `MonotonicClock` only; MISRA C++:2023 style; `common::options` warnings
as errors; 4 spaces, 120 columns, `lower_case` functions, `CamelCase` types, `kConstant`, `member_`. Match the style of
common, comments included.

Specific to TinyLM:
- **Memory.** Weights, gradients, optimizer state, activations and KV caches live in arenas sized at setup. Nothing
  allocates inside a training step or the token loop, and the tests prove it where it matters (M7: a counting
  `operator new`). Where an arena's memory comes from (static storage, as in Trader's `tools/transformer`, or one
  request to the OS at setup, for the gigabytes of training) is decided at M1 and written here.
- **Layering.** `tlm-core` links `common::base` only, never `common::common` or `common::net`, so that it builds
  wherever common-base does. `apps/` and `tests/` may use `common::common`. The ESP32 stretch goal (M9) decides how
  the kernels build without common.
- **Floating point.** common::options turns FMA contraction off (`-ffp-contract=off`, `/fp:precise`), so results do
  not change with the optimization level: a kernel that wants FMA uses intrinsics (`_mm256_fmadd_ps`, `vfmaq_f32`),
  and its test compares with a tolerance. No `==` on computed floats (`-Wfloat-equal`).
- **Randomness.** TinyLM's own generator and distributions only, never `std::*_distribution`: their numbers differ
  between standard libraries. Every run records its seed.
- **The oracle.** Python lives in `ref/` only and writes reference files to `testdata/`. They are committed, so that
  the tests run without PyTorch; keep each one small (Trader's largest was 484 KiB). Nothing in `tlm-core` or `apps/`
  runs Python.
- **Data.** Datasets, token files and checkpoints go to `data/` (git-ignored), never into git; RESULTS.md says how to
  make them again.
- Tests never touch the network. Benchmarks are programs in `bench/`, not tests: their timings depend on the machine.
- A study (M5 on: a model judged on held-out data) fixes its pass rule before its run, and nothing is tuned on its test
  set.

## Layout
- `include/tlm/<group>/`, `src/<group>/`, `tests/<group>/`. A new header goes into `include/tlm/core.hpp`, a new source
  into `tlm-core` in `CMakeLists.txt`, a new test into `tests/CMakeLists.txt`. A group starts with its milestone:
  `micro` (M0, the scalar autograd), `tensor` and `kernels` (M1), `nn` (the layers' forward and backward passes, M2 to
  M6), `train` (optimizer, schedule, data, checkpoints; M2 and M5), `tokenizer` (M4), `model` (configurations and the
  model file; M3, M6, M7), `runtime` (KV cache, sampling, the C API; M7), `quant` (M8), `eval` (M10), `grammar` (M12).
- `apps/<tool>/`: the command-line tools (`tlm-micro`, `tlm-bench`, `tlm-train`, `tlm-sample`, `tlm-tok`, `tlm-run`,
  `tlm-quant`, `tlm-eval`), each added to the root `CMakeLists.txt` when its milestone starts. `apps/` may use
  `<cstdio>`.
- `bench/`: benchmarks, run by hand. `ref/`: the oracle (`ref/README.md`). `testdata/`: its reference files, from M1
  on; the tests get the folder's path as `TLM_TESTDATA_DIR`. `docs/`: ROADMAP, LOG, TUTORIAL, RESULTS, and TASK from
  M10.
- `cmake/version.hpp.in` makes `tlm/version.hpp` (in the build tree) from the `project()` version.

## Things that bit (in common, Trader and its transformer, on these toolchains)
- A comma inside braces splits a macro argument: `CHECK(x == Shape{2, 3})` is two arguments. Put the value in a
  variable first. MSVC's traditional preprocessor also misreads a raw string containing `\"` inside `CHECK(...)`.
- Only at -O2 (`gcc-release`), GCC reports `-Wformat-truncation` for an `snprintf` into a buffer smaller than its
  longest possible output, and `-Wnull-dereference` for `REQUIRE(f() != nullptr); f()->x`: size such buffers for the
  longest output, and keep a checked pointer in a variable.
- MSVC runs out of heap (`fatal error C1060`) on very large arrays evaluated at compile time (a static object's
  constexpr constructor, a brace initializer of an array of structs that hold them): large types get constructors
  defined in their .cpp, and such arrays no braces.
- MSVC 19.32 may take a struct with a `std::array` of class-type members for one that is not nothrow
  default-constructible, which `Result` asserts: give it a `noexcept` default constructor defined in the .cpp. Write
  defaulted default constructors as `X() noexcept = default;`.
- Two builds at once can run out of memory on this laptop (16 GiB): run the presets one at a time.
- Benchmarks on this laptop vary by about 15% between runs (the `powersave` governor): report the fastest of several
  runs, and say so.

## Build & test
```bash
cmake --preset gcc-debug && cmake --build --preset gcc-debug && ctest --preset gcc-debug
```
Before finishing a change, run `gcc-release`, `clang-release`, `asan`, `tsan` and `tidy` too; all must build
warning-free and pass. MSVC (`msvc-debug`, `msvc-release`) needs Windows with Visual Studio 2022; Trader's AGENTS.md
says how to run it from WSL. It has never been built: the Linux laptop cannot.

After a fresh clone: `git submodule update --init` (common). The oracle's environment: `ref/setup_venv.sh` makes
`~/.venvs/tlm-ref`.

## Git
- A milestone's work goes on a branch `task/m<N>-<name>` (for example `task/m0-micro`), merged into `main` when the
  user says so. Never push, merge or delete branches unless the user asks.
- common is pinned by the submodule: move it to a newer commit only on purpose, with the build matrix run.
- Commits are by `Emre BALCI` with the user's personal address, not the work one that Trader uses: this clone's git
  config has it (`git config user.email`); on another machine, ask the user.
