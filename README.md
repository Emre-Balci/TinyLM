# TinyLM

A language model built from zero in C++17, specialized in small transformers: models of 0.2 to 10 million parameters,
trained for one task and run offline on small hardware (a laptop, a Raspberry Pi, a phone). Training, the tokenizer,
the inference engine, quantization and fine-tuning for the task are all C++; PyTorch only checks them.

It is a learning project, built one milestone at a time: [docs/ROADMAP.md](docs/ROADMAP.md) is the plan,
[docs/TUTORIAL.md](docs/TUTORIAL.md) explains each step, [docs/RESULTS.md](docs/RESULTS.md) has the numbers.

**Status.** The skeleton: the build, the tests and the oracle's environment. No model yet; M0's scalar autograd is
next.

## Parts

| Part | Target | What it is |
|---|---|---|
| core | `tlm-core` (`tlm::core`) | The library: tensors, kernels, layers with their backward passes, training, the tokenizer, the runtime (each from its milestone on) |
| tools | `tlm-*` | The command-line tools, one or two per milestone: `tlm-micro`, `tlm-bench`, `tlm-train`, `tlm-sample`, `tlm-tok`, `tlm-run`, `tlm-quant`, `tlm-eval` |
| tests | `tlm_tests` | Unit tests on common's harness; from M1 on, against PyTorch's reference files in `testdata/` |
| oracle | `ref/` | The Python scripts that write those reference files; never part of training or inference |

## Building

Needs CMake 3.21 or later, Ninja, and GCC or Clang with C++17 (Visual Studio 2022 on Windows). The library
[common](https://github.com/Emre-Balci/Common) comes as a submodule:

```bash
git clone --recurse-submodules https://github.com/Emre-Balci/TinyLM.git   # in a clone: git submodule update --init
cd TinyLM
cmake --preset gcc-release && cmake --build --preset gcc-release && ctest --preset gcc-release
```

Presets: `gcc-debug`, `gcc-release`, `clang-debug`, `clang-release`, `asan` (address and undefined behaviour), `tsan`,
`tidy` (clang-tidy, every warning an error); on Windows `msvc-debug`, `msvc-release`, `msvc-asan`.

The oracle's environment, `~/.venvs/tlm-ref` (PyTorch for the CPU, numpy, tiktoken):

```bash
ref/setup_venv.sh
```

## Rules

The code follows common's rules (no exceptions, no heap where it runs, `Status`/`Result`, MISRA C++:2023 style,
warnings as errors), with TinyLM's own on memory, floating point, randomness and data: see [AGENTS.md](AGENTS.md).
