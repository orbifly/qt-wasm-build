FROM ubuntu:26.04

# Use the Emscripten SDK version matching your target Qt 6 version
# Qt 6.12.1       emsdk 5.0.5
# Qt 6.11.3       emsdk 4.0.7
# Qt 6.9.3        emsdk 3.1.70
# Qt 6.8.5 (LTS)  emsdk 3.1.56
# Qt 6.7.3        emsdk 3.1.50
# Qt 6.6.2        emsdk 3.1.37
# Qt 6.5.11 (LTS) emsdk 3.1.25
# Qt 6.4.3        emsdk 3.1.14
# Qt 6.3.2        emsdk 3.0.0
# Qt 6.2.13 (LTS) emsdk 2.0.14

## Build the container by e.g.:
# docker build --build-arg QT_MAJOR=6  --build-arg QT_MINOR=12 --build-arg QT_PATCH=1  --build-arg EMSDK_VERSION=5.0.5  -t qt-wasm-build:6.12.1 .
# docker build --build-arg QT_MAJOR=6  --build-arg QT_MINOR=11 --build-arg QT_PATCH=2  --build-arg EMSDK_VERSION=4.0.7  --build-arg MULTI_THREADING="true"  -t qt-wasm-build:6.11.2_multithreading .

ARG EMSDK_VERSION=4.0.7

ARG QT_MAJOR=6
ARG QT_MINOR=11
ARG QT_PATCH=0

ARG MULTI_THREADING="false"

#make variable available at runtime
ENV QT_MAJOR=${QT_MAJOR}
ENV QT_MINOR=${QT_MINOR}
ENV QT_PATCH=${QT_PATCH}
ARG QT_VERSION=${QT_MAJOR}.${QT_MINOR}.${QT_PATCH}
ENV QT_VERSION=${QT_VERSION}

ARG QT_PATH=/opt/Qt
#make variable available at runtime
ENV QT_PATH=${QT_PATH}

# Install essential system tools and Qt 6 dependencies
# To compile Qt we need some libraries for OpenGL (We prepare GL and GlES version.)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    build-essential \
    git \
    python3 \
    libglib2.0-0 \
    cmake \
    ninja-build \
    wget \
    libgl1-mesa-dev libglu1-mesa-dev mesa-common-dev libgles2-mesa-dev libegl1-mesa-dev && \
    apt-get install -y --reinstall ca-certificates && \
    rm -rf /var/lib/apt/lists/*

RUN echo "Install EMSDK version ${EMSDK_VERSION}"

RUN cd / && \
    git clone https://github.com/emscripten-core/emsdk.git && \
    cd emsdk && \
    ./emsdk install ${EMSDK_VERSION} && \
    ./emsdk activate ${EMSDK_VERSION} && \
    echo 'source "/emsdk/emsdk_env.sh"' >> ~/.bashrc && \
    echo '. /emsdk/emsdk_env.sh > /dev/null 2>&1' > /etc/shinit && \
    . /emsdk/emsdk_env.sh && \
    emcc -v

ENV ENV=/etc/shinit
ENV EMSDK=/emsdk
ENV PATH="/emsdk:/emsdk/upstream/emscripten:${PATH}"
#Set a cache path what local users can write after the container image is built
ENV EM_CACHE=/tmp/emscripten_cache

RUN echo "Install Qt ${QT_MAJOR}.${QT_MINOR}.${QT_PATCH} = ${QT_VERSION}"

# Get the QT sourcecode
RUN mkdir --parents /opt/install_Qt && \
    cd /opt/install_Qt && \
    ( \
      wget -O /opt/install_Qt/qt-everywhere-src-${QT_VERSION}.tar.xz  https://download.qt.io/archive/qt/${QT_MAJOR}.${QT_MINOR}/${QT_VERSION}/single/qt-everywhere-src-${QT_VERSION}.tar.xz || \
      wget -O /opt/install_Qt/qt-everywhere-src-${QT_VERSION}.tar.xz  https://download.qt.io/archive/qt/${QT_MAJOR}.${QT_MINOR}/${QT_VERSION}/single/qt-everywhere-opensource-src-${QT_VERSION}.tar.xz || \
      wget -O /opt/install_Qt/qt-everywhere-src-${QT_VERSION}.tar.xz  https://download.qt.io/archive/qt/${QT_MAJOR}.${QT_MINOR}/${QT_VERSION}/src/single/qt-everywhere-opensource-src-${QT_VERSION}.tar.xz \
    ) && \
    tar -xvf qt-everywhere-src-${QT_VERSION}.tar.xz && \
    ls -l
# Creates the dir /opt/install_Qt/qt-everywhere-src-6.11.0

#Because cross-compiling requires host executables, compile a minimal desktop build of the exact same Qt version first
RUN mkdir --parents /opt/install_Qt/build-host && \
    cd /opt/install_Qt/build-host && \
    /opt/install_Qt/qt-everywhere-src-${QT_VERSION}/configure \
      -prefix ${QT_PATH}/qt-host     \
      -nomake examples               \
      -nomake tests &&               \
    cmake --build . --parallel 2 &&    \
    cmake --install .

#
# For multithreading add the option -feature-thread to the configure step
#TODO: (Because -prefix was set to ${QT_PATH}/qt-host in the configure step, you do not need to run cmake --install afterward—the compiled Wasm toolchain and qt-cmake wrapper will be ready inside {QT_PATH}/qt-wasm/qtbase/bin/.)
    
RUN set -ex && \
    mkdir --parents /opt/install_Qt/build-wasm && \
    cd /opt/install_Qt/build-wasm && \
    . /emsdk/emsdk_env.sh && \
    THREAD_FLAG=$(if [ "$MULTI_THREADING" = "true" ]; then echo "-feature-thread"; else echo ""; fi) && \
    /opt/install_Qt/qt-everywhere-src-${QT_VERSION}/configure \
      -qt-host-path ${QT_PATH}/qt-host \
      -platform wasm-emscripten        \
      -prefix ${QT_PATH}/qt-wasm       \
      -submodules qtbase,qtdeclarative,qtsvg,qtimageformats,qtwebsockets,qtlanguageserver,qtshadertools \
      $THREAD_FLAG \
      -nomake examples                 \
      -nomake tests &&                 \
    cmake --build . --parallel 2 --target qtbase qtdeclarative qtsvg qtimageformats qtwebsockets qtlanguageserver qtshadertools && \
    cmake --install . && \
    ls -l ${QT_PATH}/qt-wasm

#Important to delete Emscripten cache, otherwise normal users can't write there.
RUN rm -R /opt/install_Qt; rm -R /tmp/emscripten_cache

ENV PATH="${QT_PATH}/qt-wasm/bin:${QT_PATH}/qt-wasm:${PATH}"
ENV Qt${QT_MAJOR}_DIR="${QT_PATH}/qt-wasm/lib/cmake/Qt${QT_MAJOR}"

WORKDIR ${QT_PATH}/qt-wasm

# Build a project for WASM with:
# ${QT_PATH}/qt-wasm/bin/qt-cmake -S . -B ./build && cmake --build ./build
