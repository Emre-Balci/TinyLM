#!/bin/bash
# Makes the Python environment of ref/, ~/.venvs/tlm-ref: PyTorch for the CPU, numpy and tiktoken, at the versions of
# requirements.txt. ref/ is TinyLM's test oracle and nothing else: its scripts write the reference files of testdata/
# that the C++ tests read. No Python runs in training or inference.
#
#   ref/setup_venv.sh            # make it, or bring it to requirements.txt
#
# Needs python3-venv (Ubuntu 24.04: sudo apt install python3.12-venv). On a network that inspects TLS, pip uses the
# system's certificate store (PIP_CERT below): never turn verification off.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
VENV="${VENV:-$HOME/.venvs/tlm-ref}"
INDEX=https://download.pytorch.org/whl/cpu

if [ ! -x "$VENV/bin/python" ]; then
    python3 -m venv "$VENV"
fi
if [ -f /etc/ssl/certs/ca-certificates.crt ]; then
    export PIP_CERT=/etc/ssl/certs/ca-certificates.crt
fi
"$VENV/bin/python" -m pip install --quiet --upgrade pip
# PyTorch's wheels are on PyTorch's own index; numpy and tiktoken come from PyPI.
"$VENV/bin/python" -m pip install --quiet --extra-index-url "$INDEX" -r "$HERE/requirements.txt"
"$VENV/bin/python" -c 'import sys, numpy, tiktoken, torch; print("python", sys.version.split()[0], "numpy",
      numpy.__version__, "tiktoken", tiktoken.__version__, "torch", torch.__version__, "threads",
      torch.get_num_threads())'
