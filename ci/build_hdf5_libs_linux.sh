#!/usr/bin/env bash
# Run in manylinux_2_28_x86_64 with the target Python on PATH.
# HDF5_INCLUDEDIR must contain the matching 2.3.0 serial build's headers.
set -euo pipefail
: "${HDF5_INCLUDEDIR:?Set HDF5_INCLUDEDIR to the HDF5 2.3.0 headers}"
src=$(cd "$(dirname "$0")/.." && pwd)
dest=${1:-"$src/dist"}
mkdir -p "$dest"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
python -m venv "$work/env"
source "$work/env/bin/activate"
python -m pip install --only-binary=:all: --index-url https://test.pypi.org/simple/ hdf5-libs==2.3.0
lib=$(python -c 'from importlib.metadata import distribution; print(distribution("hdf5-libs").locate_file("hdf5_libs/lib"))')
mkdir "$work/lib"
for name in hdf5 hdf5_hl; do
  ln -s "$lib/lib$name.so.320" "$work/lib/lib$name.so"
done
export HDF5_LIBDIR="$work/lib"
python -m pip wheel --no-deps -w "$work/raw" "$src"
# Both excluded SONAMEs come from the wheel's pinned runtime dependency.
auditwheel repair --only-plat --plat manylinux_2_28_x86_64 --exclude libhdf5.so.320 \
  --exclude libhdf5_hl.so.320 -w "$dest" "$work"/raw/*.whl
