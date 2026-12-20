# Log

What each step taught: its shapes, what went wrong and how it was fixed. Newest last, one section per step.

## 2026-12-20 · The skeleton
- The build follows Trader's and Logger's: CMake presets (Ninja, `build/<preset>`), common as the submodule
  `external/common`, its `common::options` on every target of TinyLM, its test harness. `EXCLUDE_FROM_ALL` builds only
  the parts of common that TinyLM links: common-base.
- A change from the first roadmap, which said `tlm-core` would depend on nothing: it links common-base, for Status,
  Result, Span, MappedFile and the rules that come with them, and because the code of Trader's `tools/transformer` is
  written on them. common-base builds for every target of M9 but the ESP32, which M9 decides.
- The oracle's environment pins the PyTorch and numpy that Trader's transformer used on this laptop, and tiktoken
  0.14.0 for M4.
