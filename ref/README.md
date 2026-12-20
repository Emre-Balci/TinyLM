# ref/: the oracle

TinyLM's C++ is checked against PyTorch. The scripts here compute the same things in Python and write reference files
to `testdata/`, which the C++ tests read. They are the only Python in TinyLM: nothing in training or inference runs
them, and the tests run without them, because the reference files are committed.

## Setup

`ref/setup_venv.sh` makes `~/.venvs/tlm-ref`, with PyTorch for the CPU, numpy and tiktoken at the versions of
`requirements.txt` (`VENV=...` for another place). Run a script with that environment's Python:

```bash
~/.venvs/tlm-ref/bin/python ref/<script>.py
```

## Rules

- A script makes its reference files from a fixed seed, and says in its first lines which test reads them.
- Reference files stay small (a few hundred KiB at most): small shapes show the same bugs as large ones.
- The format of the reference files comes with M1 and is described here.
