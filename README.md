# qt-wasm-build
A container to build C++ with Qt for WebAssembly

## Vision
### Clean build
A build should always be independet from the machine you build it on. For this it is perfect to have a container where the versions of all build-tools (cmake, compiler, libraries, ninja, ...) are well definied.

### Security
When you clone any repository from Github an run the build with the rights of your use account - you really run anything out of your control. Who ever took the time to read the whole CmakeLists.txt and who is sure to know cmake good enought to find all ways how attacking code could hide a harmfull command.

Building in a docker, all commands can just run in the context of a docker and just read/write the volumes mounted to the docker. That should just be the `./src` and `./build` directory of your project.

Specifically in this case of code for WebAssembly we can get a high security level when:

* Build runs in a docker container
* Build artifact is used in a docker container (backend or wasm-frontend)
* Frontend runs in the browser, wir the usual isolation from the system.

### Contianer from the original sources
This Dockerfile uses just a few sources to build the container image:

* Ubuntu from Dockerhub as base image
* Emsdk from github.com
* Qt from qt.io

There is no 
When you trust this sources, you can trust this Dockerfile. (Build the container image by yourself so you don't have to trust me.)

## How to build the container for a specific Qt version
Using Args in the Dockerfile it is possible to set the Qt version and emsdk version.

For example use ***Qt 6.12.1*** with the corresponding ***emsdk 5.0.5*** and name the container image as ***qt-wasm-build:6.12.1***

```docker build --build-arg QT_MAJOR=6  --build-arg QT_MINOR=12 --build-arg QT_PATCH=1  --build-arg EMSDK_VERSION=5.0.5  -t qt-wasm-build:6.12.1 .```

For example use ***Qt 6.11.2*** with the corresponding ***emsdk 4.0.7*** with enabled multithreading and name the container image as ***qt-wasm-build:6.11.2_multithreading***

```docker build --build-arg QT_MAJOR=6  --build-arg QT_MINOR=11 --build-arg QT_PATCH=2  --build-arg EMSDK_VERSION=4.0.7  --build-arg MULTI_THREADING="true"  -t qt-wasm-build:6.11.2_multithreading .```

### Fitting versions
There is a suggested emsdk version for each Qt version:

| Qt version   | Emsdk version |
| ------------ | ------------- |
| Qt 6.12.0    | emsdk 5.0.5   |
| Qt 6.11.0    | emsdk 4.0.7   |
| Qt 6.9       | emsdk 3.1.70  |
| Qt 6.8 (LTS) | emsdk 3.1.56  |
| Qt 6.7       | emsdk 3.1.50  |
| Qt 6.6       | emsdk 3.1.37  |
| Qt 6.5 (LTS) | emsdk 3.1.25  |
| Qt 6.4       | emsdk 3.1.14  |
| Qt 6.3       | emsdk 3.0.0   |
| Qt 6.2 (LTS) | emsdk 2.0.14  |