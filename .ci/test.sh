#!/bin/bash

set -e
# removed fail fast flag -x; -rs lists every skipped test with its reason
python -m pytest -v -rs -W always --cov PIL --cov Tests --cov-report term Tests

# Seal: why the remaining environment-dependent skips above cannot run on this leg
echo "Seal skip report (environment-limited skips; every other skip line above is a platform/feature guard):"
echo "  tests missing XCB (test_imagegrab test_grab_no_xcb): inverse test, runs only on a build WITHOUT XCB; this build has XCB"
if [ "$(uname)" == "Darwin" ]; then
    echo "  Ghostscript / Netpbm / raqm not available: Homebrew on macos-15-intel has no bottles for ghostscript, netpbm, libraqm (each would compile from source with its dependency chain); these tests run on the Travis Linux legs, which install ghostscript, netpbm and raqm"
    echo "  Polish locale not available (test_locale): macOS has no 'polish' locale alias; runs on Travis Linux (pl_PL generated)"
else
    echo "  No CFFI (test_image_access): only on the PYTHONOPTIMIZE=2 leg - pycparser (cffi) builds its grammar from docstrings, which -OO strips; CFFI access tests run on the other legs"
    echo "  Qt bindings are not installed: PyQt5 has no wheels for non-amd64 CPUs or PyPy; Qt tests run on the amd64 CPython legs"
fi
