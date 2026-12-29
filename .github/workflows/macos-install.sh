#!/bin/bash

set -e

# Seal: the macos-15-intel image already ships libtiff, webp, little-cms2, freetype
# (and jpeg-turbo, a libtiff dependency) and cmake; installing or upgrading them, or
# openjpeg/openblas, compiles a dozen formulae from source (no bottles for this
# image). Only install what is missing and has a bottle.
for formula in libtiff jpeg-turbo libimagequant webp little-cms2 freetype; do
    if ! brew list --versions "$formula"; then
        brew install "$formula"
    fi
done
# openjpeg 2.3.1, zlib 1.2.11 and libtiff 4.1.0 (the release-era versions, from
# pillow-depends) into /opt/seal-deps; test.yml points JPEG2K_ROOT/ZLIB_ROOT/TIFF_ROOT
# there, so they come ahead of /usr/local/lib in setup.py's search. Homebrew openjpeg
# has no bottle (would compile cmake, doxygen, ...); depends/install_openjpeg.sh
# installs to /usr, which SIP protects. Pillow 7.2.0's setup.py does not search the
# macOS SDK for zlib, and its tests fail against Homebrew's current zlib (2-part
# version string) and libtiff 4.7 (tag/ICC/rational handling).
PILLOW_DEPENDS=https://raw.githubusercontent.com/python-pillow/pillow-depends/503ff2ff53e2f0446aa06a4a6c6cb17361b108e2
sudo mkdir -p /opt/seal-deps
pushd depends
curl -fsSL --retry 5 -o openjpeg-2.3.1.tar.gz $PILLOW_DEPENDS/openjpeg-2.3.1.tar.gz
tar -xzf openjpeg-2.3.1.tar.gz
(cd openjpeg-2.3.1 && cmake -DCMAKE_INSTALL_PREFIX=/opt/seal-deps -DCMAKE_BUILD_TYPE=Release -DBUILD_CODEC=OFF -DCMAKE_POLICY_VERSION_MINIMUM=3.5 . > /dev/null && make -j4 > /dev/null && sudo make install)
curl -fsSL --retry 5 -o zlib-1.2.11.tar.xz $PILLOW_DEPENDS/zlib-1.2.11.tar.xz
tar -xJf zlib-1.2.11.tar.xz
# zutil.h redefines fdopen() against current macOS SDKs; predefine it
(cd zlib-1.2.11 && CFLAGS="-O2 -Dfdopen=fdopen" ./configure --prefix=/opt/seal-deps && make -j4 && sudo make install)
curl -fsSL --retry 5 -o tiff-4.1.0.tar.gz $PILLOW_DEPENDS/tiff-4.1.0.tar.gz
tar -xzf tiff-4.1.0.tar.gz
(cd tiff-4.1.0 && ./configure --prefix=/opt/seal-deps --disable-dependency-tracking --with-zlib-include-dir=/opt/seal-deps/include --with-zlib-lib-dir=/opt/seal-deps/lib --disable-lzma --disable-zstd --disable-webp --disable-jbig > /dev/null && make -j4 > /dev/null && sudo make install > /dev/null)
ls -l /opt/seal-deps/lib
popd

PYTHONOPTIMIZE=0 pip install --index-url 'https://:2020-06-30T10:43:17.228801Z@time-machines-pypi.sealsecurity.io/' cffi
pip install --index-url 'https://:2020-06-30T10:43:17.228801Z@time-machines-pypi.sealsecurity.io/' coverage
pip install --index-url 'https://:2020-06-30T10:43:17.228801Z@time-machines-pypi.sealsecurity.io/' olefile
pip install --index-url 'https://:2020-06-30T10:43:17.228801Z@time-machines-pypi.sealsecurity.io/' -U pytest
pip install --index-url 'https://:2020-06-30T10:43:17.228801Z@time-machines-pypi.sealsecurity.io/' -U pytest-cov
pip install --index-url 'https://:2020-06-30T10:43:17.228801Z@time-machines-pypi.sealsecurity.io/' pyroma
pip install --index-url 'https://:2020-06-30T10:43:17.228801Z@time-machines-pypi.sealsecurity.io/' test-image-results

# numpy installs from a binary wheel (1.18.5 on 3.5, 1.19.0 on 3.6-3.8), so the
# openblas brew formula and ~/.numpy-site.cfg are not needed
# Qt bindings so the ImageQt tests run (abi3 wheel, no compile)
pip install --only-binary :all: --index-url 'https://:2020-06-30T10:43:17.228801Z@time-machines-pypi.sealsecurity.io/' PyQt5
pip install --only-binary numpy --index-url 'https://:2020-06-30T10:43:17.228801Z@time-machines-pypi.sealsecurity.io/' numpy "setuptools<=47.3.2"

# extra test images
pushd depends && ./install_extra_test_images.sh && popd
