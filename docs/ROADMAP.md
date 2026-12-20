# Roadmap

TinyLM builds a language model from zero in C++17 and specializes in small transformers: models of 0.2 to 10 million
parameters, trained for one task and run offline on small hardware. Fifteen milestones in six phases; each ends with
a tool that runs and a test that proves it. At 8 to 10 hours a week, about 9 to 10 months.

This file is the plan. Tick a milestone when its "done when" holds; its numbers go to [RESULTS.md](RESULTS.md), what
it taught to [LOG.md](LOG.md), how and why to [TUTORIAL.md](TUTORIAL.md).

## Progress

- [ ] M0 · The skeleton and a scalar autograd (the skeleton: done on 2026-12-20)
- [ ] M1 · Tensors and a fast matmul
- [ ] M2 · The training loop, with the simplest model
- [ ] M3 · GPT, forward and backward by hand
- [ ] M4 · A byte-level BPE tokenizer
- [ ] M5 · The first real model: TinyStories
- [ ] M6 · Modern blocks, and what each one buys
- [ ] M7 · The runtime
- [ ] M8 · Quantization: INT8, then INT4
- [ ] M9 · Small hardware
- [ ] M10 · The task: budget, data and evaluation
- [ ] M11 · Fine-tuning and LoRA
- [ ] M12 · Constrained decoding
- [ ] M13 · Encoders and distillation
- [ ] M14 · A task model inside one of your apps

## The decisions that shape everything

- **C++ is the product; PyTorch only checks it.** The scripts of `ref/` write reference files to `testdata/`, and the
  C++ tests compare against them; the files are committed, so the tests run without PyTorch. No Python runs in
  training or inference.
- **Two layers of code.** `tlm-core` trains and runs models. It links common-base only (Status, Result, Span, the
  containers, MappedFile), never common or common-net, so it goes wherever common-base goes: Linux on x86-64 and ARM
  (a Raspberry Pi), Android, Windows. Nothing in it throws, and nothing allocates inside a training step or the token
  loop: memory comes from arenas sized at setup. `apps/` holds the command-line tools (`tlm-*`), which may use common.
  The ESP32 stretch goal of M9 has no common-base: M9 decides how its kernels build without it.
- **Backward passes by hand, per layer**, as llm.c does, not a general autograd engine: a fixed small architecture
  needs about 15 operations, and writing each gradient is the way to understand it. M0's scalar autograd teaches the
  idea first.
- **fp32 to train, integers to deploy.** No mixed precision: the laptop's CPU has no bf16.
- **The same results on every compiler.** TinyLM's own random number generator and distributions:
  `std::normal_distribution` gives different numbers under libstdc++ and MSVC, so one seed would make different
  models. common::options turns FMA contraction off (`-ffp-contract=off`, `/fp:precise`): a kernel that wants FMA
  says so with intrinsics.
- **Budget first, then train.** Before a model is trained, its budget is written down: parameters, bytes, KV cache,
  tokens/s on the target. A study's pass rule is fixed before its run, as in Trader's research.
- **Every milestone ends** with its numbers, its log, its tutorial section, and a merge into `main` when the user says
  so.

## The machine

The laptop: Intel i7-6700HQ (4 cores, 8 threads, AVX2 and FMA, no AVX-512), 16 GiB RAM, GTX 960M with 4 GiB; Ubuntu
24.04, GCC 13.3, Clang 18.1.

Training costs about 6 × parameters × tokens floating-point operations. If the kernels reach 50 to 100 GFLOP/s (M1's
goal), 100M tokens take a few hours for a model of 1 to 2M parameters and about a day for 5 to 8M: models up to about
8M parameters are pretrained here, the scale this project is about anyway. The GPU (Maxwell, sm_50) is not on the
path: recent CUDA releases dropped it (a 12.x toolkit still builds for it), and a larger base model would be trained
on a rented GPU.

Small targets: a Raspberry Pi (ARM64 with NEON) or a phone (Android NDK) first; an ESP32-S3 as the stretch goal.

## Phase 0: Foundations (about 1 month)

### M0 · The skeleton and a scalar autograd (1 week)
The skeleton is done (2026-12-20): CMake presets, common, `tlm-core`, `tlm_tests`, `ref/` and these notes.

- **Output:** `tlm-micro`, a scalar autograd engine that trains a tiny MLP on a 2-D toy dataset:
  1. a random number generator of TinyLM's own, with uniform and normal numbers that are the same on every compiler;
  2. a tape of scalar values (bounded capacity, no heap), each with its value, its gradient, its operation and its
     inputs;
  3. operations: add, multiply, power, exp, tanh, ReLU (subtract and divide made from them);
  4. `backward()`: one pass over the tape in reverse. The tape is built in evaluation order, so in reverse every value
     comes after all the values computed from it;
  5. an MLP of two hidden layers (tanh), trained by gradient descent on two interleaved half-moons made by the
     generator.
- **Done when:** every operation's gradient matches central finite differences (in double, within 1e-6), and the MLP
  classifies at least 95% of a held-out set correctly.
- **Read:** Karpathy's micrograd video ("The spelled-out intro to neural networks and backpropagation"); then write it
  in C++ without looking.

### M1 · Tensors and a fast matmul (2 to 3 weeks)
- **Output:** the fp32 tensor of `tlm-core` (row-major; shapes and views by offset) in arenas; forward operations:
  matmul, add, softmax, layer norm, GELU, cross-entropy; a reader of the reference files of `testdata/`; `tlm-bench
  matmul`, the GFLOP/s of each version: naive, loop-reordered, cache-blocked, an AVX2/FMA micro-kernel, multithreaded.
- **Done when:** every operation matches PyTorch's output on the reference files (relative error at most 1e-5), and the
  matmul reaches about half of OpenBLAS's GFLOP/s on this laptop (OpenBLAS installed only to compare).
- **Start from:** Trader's `tools/transformer` (branch `task/transformer-cpp`, not merged) has Tensor views, an Arena,
  elementwise operations and a packed matmul (6 to 8 GFLOP/s), already on common's Status, Result and Span. Decide
  with the user whether to bring them over or write them again.
- **Read:** Goto and van de Geijn, "Anatomy of High-Performance Matrix Multiplication" (2008).

## Phase 1: A language model from zero (about 2.5 months)

### M2 · The training loop, with the simplest model (2 weeks)
- **Output:** `tlm-train` and `tlm-sample` for a character-level bigram model, then an MLP model (Bengio et al., 2003),
  on Tiny Shakespeare: the backward pass of cross-entropy, AdamW, batches, a train and validation split, a CSV log.
- **Done when:** started from the same weights and fed the same batches (both from files), C++ and PyTorch report the
  same losses for the first 50 steps (within 1e-4).
- **Read:** Karpathy's makemore videos, parts 1 and 2.

### M3 · GPT, forward and backward by hand (4 weeks)
- **Output:** GPT-2's blocks, each with its forward and backward pass: token and position embeddings, layer norm,
  causal multi-head attention, the GELU MLP, residual connections, an output head tied to the token embedding; the
  activations in one arena sized at setup; `tlm-train --arch gpt` on Tiny Shakespeare.
- **Done when:** each layer passes a finite-difference gradient check; the whole model's gradients match PyTorch's for
  the same weights (within 1e-4); the validation loss follows a PyTorch run of the same configuration; samples read like
  Shakespeare.
- **Start from:** the forward layers of Trader's `tools/transformer`.
- **Read:** "Let's build GPT: from scratch, in code, spelled out"; once your version works, llm.c's `train_gpt2.c`, the
  same in about 1,000 lines of C.

### M4 · A byte-level BPE tokenizer (2 weeks)
- **Output:** `tlm-tok train|encode|decode` and a tokenizer file; GPT-2's pre-split written by hand (`std::regex` has
  no Unicode classes); special tokens.
- **Done when:** `decode(encode(x)) == x` for every test file, invalid UTF-8 included; with GPT-2's merges loaded, the
  token ids equal tiktoken's on a test text.
- **For small models:** GPT-2's 50,257 tokens at width 256 are 12.9M embedding parameters, more than the rest of a tiny
  model: use 2k to 8k tokens.
- **Read:** "Let's build the GPT Tokenizer", and minbpe.

### M5 · The first real model: TinyStories (2 to 3 weeks, and the training time)
- **Output:** token files (uint16, memory-mapped through common's MappedFile); learning-rate warmup and cosine decay,
  gradient clipping and accumulation, checkpoints and resume, evaluation and samples during training; a model of 1 to
  5M parameters, trained overnight, that writes coherent short stories.
- **Done when:** a resumed run is bit-identical to one that never stopped; RESULTS.md has the loss curve, samples, and a
  table of three model sizes trained on the same tokens.
- **For small models:** a model is trained once and run many times, so train small models on many more tokens than
  "compute-optimal" says.
- **Read:** Eldan and Li, "TinyStories: How Small Can Language Models Be and Still Speak Coherent English?" (2023).

## Phase 2: Architecture for small models (about 3 weeks)

### M6 · Modern blocks, and what each one buys
- **Output:** a model configured by a JSON file (`--config model.json`): RMSNorm, RoPE, SwiGLU, no biases,
  grouped-query and multi-query attention, layers shared across depth, deep-thin against wide-shallow shapes.
- **Done when:** each new operation passes its gradient checks and matches PyTorch; RESULTS.md has a table of each
  change alone, at the same parameter count and tokens: which ones pay at this scale.
- **Read:** the LLaMA paper (Touvron et al., 2023) for the blocks; MobileLLM (Liu et al., 2024) for what works below a
  billion parameters. Check its claims on your data.

## Phase 3: An inference engine for small hardware (about 2 months)

### M7 · The runtime (3 weeks)
- **Output:** `libtlm` with a C API (`tlm.h`) and `tlm-run`, apart from the training code: a memory-mapped model file
  in TinyLM's format, a KV cache, sampling (greedy, temperature, top-k, top-p, repetition penalty; seeded), streaming,
  nothing allocated after loading; it reports tokens/s, the time to the first token and peak memory.
- **Done when:** with the KV cache, the tokens are the same as recomputing every step; a test with a counting `operator
  new` shows no allocation per token; the runtime loads GPT-2 small's released weights (124M, converted by a script of
  `ref/`) and gives PyTorch's logits: the engine runs a real LLM.
- **Start from:** Trader's `KvCache` and its weights file (`tools/transformer/notes/weights-format.md`).
- **For small models:** the KV cache holds 2 × layers × context × KV heads × head size values. At width 256, 8 layers
  and 512 tokens of context, that is 8 MiB in fp32, as much as the int8 weights; grouped-query attention and an int8
  cache cut it 4 to 16 times.
- **Read:** llama2.c's `run.c`.

### M8 · Quantization: INT8, then INT4 (3 weeks)
- **Output:** `tlm-quant --type q8|q4 --group 32` (weights only, a scale per group of 32), integer dot-product kernels
  for AVX2; an int8 KV cache as an option.
- **Done when:** a table of file size, tokens/s and perplexity for f32, q8 and q4; q8 costs under about 1% of
  perplexity; for q4, the tensors that must stay q8 are known.
- **For small models:** a tiny model has little redundancy and loses more to quantization than a large one;
  quantization-aware training is the stretch goal.
- **Read:** llama.cpp's Q8_0 and Q4_0 formats; Dettmers et al., "LLM.int8()" (2022).

### M9 · Small hardware (3 weeks)
- **Output:** a CMake toolchain for aarch64; NEON kernels beside the AVX2 ones; the tests run on the laptop under
  qemu-aarch64; benchmarks on a Raspberry Pi or a phone (Android NDK; common builds `android-arm64`). Optional: a
  WebAssembly page. Stretch: an ESP32-S3 port (weights in flash, one static arena, no heap) of a model of at most 1M
  int8 parameters.
- **Done when:** greedy decoding gives the same tokens on x86-64 and ARM for the test prompts; RESULTS.md has tokens/s,
  memory and file size per device.
- **Read:** the ESP32 ports of llama2.c, which run its 260K-parameter TinyStories model on an ESP32-S3.

## Phase 4: Specializing on a task (about 2.5 months)

### M10 · The task: budget, data and evaluation (2 weeks)
- **Output:** `docs/TASK.md`, written before any training: the task, the target device and the budget (for example at
  most 2 MB, at least 20 tokens/s on the Pi, at least 95% exact match); a generator of synthetic data in C++ (templates
  or a grammar; paraphrases from a large LLM only if its terms allow training on its outputs, and each kept only if a
  validator accepts it); a frozen test set; `tlm-eval` (exact match, the share of valid outputs, latency p50 and p95,
  peak memory).
- **Done when:** `tlm-eval` scores a trivial baseline (keyword rules).
- **For small models:** for a narrow task, the data matters more than the model.

### M11 · Fine-tuning and LoRA (3 weeks)
- **Output:** a prompt format with special tokens and the loss on the answer's tokens only; full fine-tuning; LoRA
  (rank-r adapters on the attention and MLP projections, the base frozen), saved as adapter files of a few KB that are
  swapped or merged at load time.
- **Done when:** LoRA passes its gradient checks; merged and unmerged adapters give the same logits; a table compares
  training on the task's data alone, the TinyStories base fully fine-tuned, and the base with LoRA.
- **Read:** Hu et al., "LoRA: Low-Rank Adaptation of Large Language Models" (2021).

### M12 · Constrained decoding (2 to 3 weeks)
- **Output:** a grammar (a subset of GBNF) compiled into a state machine that masks, at each step, the tokens the
  grammar cannot accept; `tlm-run --grammar task.gbnf`.
- **Done when:** every test output parses; a table of the task score with and without the grammar, and what the mask
  costs per token.
- **The hard part:** a token can span several symbols of the grammar, or end inside one.
- **Read:** llama.cpp's grammars (GBNF).

### M13 · Encoders and distillation (3 weeks)
- **Output:** an encoder (the same blocks without the causal mask, and a pooled classification head) for label and
  slot tasks; logit distillation (the KL divergence at a temperature T) from the best task model into a student 4 to 10
  times smaller.
- **Done when:** one table on the task: the teacher, the student with and without distillation, and the encoder, by
  score, size and latency on the target.
- **Note:** logit distillation needs one tokenizer for both, so the teacher is a TinyLM model; a large external LLM
  teaches only through data (M10).
- **Read:** Hinton et al., "Distilling the Knowledge in a Neural Network" (2015).

## Phase 5: The final project (about 1 month)

### M14 · A task model inside one of your apps
- **Output:** the model, offline on the target device, called through `tlm.h` from one of your C++ apps, and a report
  of the budget against what was reached.
- **Done when:** TASK.md's budget is met, or the report says which part is not, and why.

The proposed task (decided at M10): **a plain-language question to a read-only OBD-II request, in Elm327Controller.**
"How hot is the engine?" becomes mode 01, PID 05. The domain is narrow (0.5 to 2M parameters should do), the data
comes from the standard PID table, the grammar can only produce read-only requests (and Elm327Controller's read-only
mode still checks every request before it is sent), and Elm327Controller already runs on Android.

Other tasks: in Trader, a description to a rule-set JSON, with `trader bot check` as a ready validator; in Logger,
classifying log lines on the device (an encoder task).

## For later

- An embedding model and semantic search on the device: M13's encoder, with contrastive training.
- Speculative decoding: prompt-lookup drafting suits structured outputs.
- Pretraining a larger base model on a rented GPU, with TinyLM's own CUDA kernels.
- Not mixture-of-experts: it saves compute and costs memory, and memory is what small devices lack.
