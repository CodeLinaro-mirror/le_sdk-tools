# About The TensorFlow Lite Debian Docker Image

## Table of Contents

* [TFLite Docker Images](#Docker_images)
    * [tflite_build](#tflite_build)
    * [tflite_deploy_arm64](#tflite_deploy)
* [Workflow](#Workflow)
    * [How to build](#How_to_build)
    * [Running the tflite deploy container](#Running_the_container)
        * [Setting up the platform](#Platform_model_file_and_folder_setup)
        * [How to run the qairt deploy container](#Run_the_qairt_deploy_container)
    * [How to use the tflite-debian container](#Using_the_container)

<div id="Docker_images">

## TFLite Docker Images

Two TensorFlow Lite Docker images are provided:

- Build Image (tflite_build):
  - Based on Debian Trixie Slim
  - Cross-compilation environment for ARM64 targets
  - Contains all build tools and dependencies

- Deploy Image (tflite_deploy_arm64):
  - Based on Debian Trixie Slim
  - Specifically for ARM64 architecture
  - Contains only the necessary runtime components for target devices

This separation allows for efficient development and cross-compilation on the host system while ensuring minimal deployment footprint to ARM64-based target devices.

<div id="tflite_build">

### tflite_build (cross-compilation environment)

    1. Start from Debian Trixie Slim
    2. Add ARM64 architecture support for cross-compilation
    3. Install build dependencies:
       - Cross-compilation toolchain (crossbuild-essential-arm64)
       - CMake, Ninja, Git, and other build tools
       - ARM64 libraries: libprotobuf-dev
    4. Clone TensorFlow Lite (v2.16.2) from GitHub
    5. Clone meta-qcom-distro and apply TFLite patches
    6. Clone and build dependencies:
       - Flatbuffers (v23.5.26)
       - Abseil-cpp (compatible with TFLite 2.16)
    7. Download and extract QNN SDK (optional, via TFLITE_ARG_QNP_VERSION):
       - Copy QNN headers to /usr/include
       - Copy QNN libraries for CPU, GPU, HTP, and DSP backends
       - Copy Hexagon DSP libraries (v66, v68, v73, v75) to
         /usr/share/hexagon-dsp/hexagon/<arch>
    8. Build TensorFlow Lite with:
       - XNNPACK acceleration
       - GPU delegate support
       - Benchmark and label_image tools
    9. Install compiled binaries to deploy directory

<div id="tflite_deploy">

### tflite_deploy_arm64 (ARM64 runtime image)

    1. Start from ARM64 Debian Trixie Slim
    2. Install runtime dependencies:
       - bash-completion, nano (utilities), ca-certificates
    3. Add the QLI Debian archive (apt/ config, signing key reused from build stage)
    4. Install FastRPC (libfastrpc1) and Adreno GPU drivers (adreno-* packages, libgbm-msm1)
    5. Create 'tflite' user with qcom group membership
    6. Add user to video and kmem groups for device access
    7. Copy compiled TensorFlow Lite binaries and libraries from build stage
    8. Set file ownership and increase file descriptor limits
    9. Switch to non-root 'tflite' user for execution

<div id="Workflow">

## Workflow

<div id="How_to_build">

### How to build

Building tflite_deploy_arm64: minimal set of runtime binaries needed to execute TensorFlow Lite use-cases are available in this image.

#### Build without QNN SDK (TensorFlow Lite only):
```bash
docker build --target tflite_deploy_arm64 -t <desired-image-name> .
```

#### Build with QNN SDK support (optional):
```bash
docker build --build-arg TFLITE_ARG_QNP_VERSION=<version, e.g. 2.39.0.250925> --target tflite_deploy_arm64 -t <desired-image-name> .
```

#### Build with CPU usage limitation (optional):
```bash
docker build --build-arg TFLITE_ARG_MAX_JOBS=<number, e.g. 4> --target tflite_deploy_arm64 -t <desired-image-name> .
```

#### Build with both QNN SDK and CPU limitation:
```bash
docker build \
  --build-arg TFLITE_ARG_QNP_VERSION=<version, e.g. 2.39.0.250925> \
  --build-arg TFLITE_ARG_MAX_JOBS=<number, e.g. 4> \
  --target tflite_deploy_arm64 \
  -t <desired-image-name> .
```

**Build Arguments:**
- `TFLITE_ARG_QNP_VERSION`: (Optional) QNN SDK version for DSP/HTP acceleration support. If not provided, the container builds with TensorFlow Lite functionality only (CPU, GPU, and XNNPACK acceleration).
- `TFLITE_ARG_MAX_JOBS`: (Optional) Maximum number of CPU threads to use during Docker build operations (git clone, make, cmake). Valid values: 1 to $(nproc). If not provided, all available CPU cores will be used (default behavior).

**Note on CPU Limitation:**
The `TFLITE_ARG_MAX_JOBS` parameter helps control system resource usage during builds, which is useful for:
- Systems with limited memory where using all CPU cores may cause out-of-memory errors
- Shared build servers where you want to limit resource consumption
- Preventing system slowdown during builds by reserving CPU cores for other tasks

To monitor CPU usage during build, run `htop` or `top` in a separate terminal.

<div id="Running_the_container">

### Running the tflite deploy container

The TFLite container requires access to GPU devices and DSP accelerators.

In order to run the qairt container, please make use of the tflite arm64 deploy image built earlier and specify the 'host' network mode.

Any required platform resources like GPU, DSP, video device nodes and any other system folders/volumes need to be propagated and explicitly exposed to the Docker container.

This is achieved with the help of:

* uploading a matching target-specfic CDI file;
* creating all of the required target folders used for the local model data storage;
* uploading the model-specific data accordingly;
* setting the appropriate target model data file and folder access permissions;
* listing the model-specific platform to container folder/volume mappings in the container run command.

A few of these platform device/folder/volume bindings are specified through CDI files - one for each supported target platform and OS combination.

> **Note:** CDI files are located in and named: `tflite-debian/cdi/\<hardware\>-\<platform\>-tflite.json`;

The CDI file needed for a specific hardware platform needs to be copied to the /etc/cdi/ directory on the target device storage.

Please create this directory first, if it does not exist as follows:

```bash
sudo mkdir -p /etc/cdi
sudo chmod 755 /etc/cdi
```

<div id="Platform_model_file_and_folder_setup">

### Platform model file and folder setup

Set the root path for the user content by exporting the following environment variable in a platform terminal:

```bash
# Standard path for TFLite content under user's home directory
export TFLITE_USER_CONTENTS_ROOT=$HOME/downloads/tflite
```

Then create the required directory structure:

```bash
mkdir -p ${TFLITE_USER_CONTENTS_ROOT}/media
mkdir -p ${TFLITE_USER_CONTENTS_ROOT}/models
mkdir -p ${TFLITE_USER_CONTENTS_ROOT}/labels
```

**Before running the tflite arm64 deploy container, please upload your models and model-specific data into these directories.**

<div id="Run_the_qairt_deploy_container">

### Commands to run the tflite deploy container:

> **Note:** If your platform and OS combo do not support adb connectivity, please use the onboard Ethernet/WLAN network to access the device over ssh and adapt the execution of the commands listed below accordingly.

Set the root path for the user content by exporting the following environment variable in a platform terminal:

```bash
# Standard path for TFLite content under user's home directory
export TFLITE_USER_CONTENTS_ROOT=$HOME/downloads/tflite
```

Push the CDI file to the device:

```bash
adb push tflite-debian/cdi/<hardware>-<platform>-tflite.json /etc/cdi/tflite.json
```

Push the deploy Docker image to the device and load it:

```bash
export TFLITE_DEVICE_TEST_PATH="<target_device_path>"
export TFLITE_DOCKER_IMAGE="<path_to_docker_image_file>"
adb shell mkdir -p "${TFLITE_DEVICE_TEST_PATH}"
adb push "${TFLITE_DOCKER_IMAGE}" "${TFLITE_DEVICE_TEST_PATH}/${TFLITE_DOCKER_IMAGE}"
adb shell docker load -i "${TFLITE_DEVICE_TEST_PATH}/${TFLITE_DOCKER_IMAGE}"
```

Now run the deploy Docker container:

```bash
adb shell docker run -it -d --net host \
  --device qualcomm.com/device=tflite \
  -v ${TFLITE_USER_CONTENTS_ROOT}:/home/tflite/downloads/tflite \
  -h tflite --name tflite <desired-image-name>
```

**What the CDI configuration provides:**
- GPU device access (`/dev/kgsl-3d0`)
- DMA heap access (`/dev/dma_heap/system`)
- FastRPC DSP access (`/dev/fastrpc-cdsp`)
- Platform-specific DSP library mounts (e.g., `/usr/lib/dsp`)
- Device model information mount (`/run/device-model`)

<div id="Using_the_container">

### How to use the tflite-debian container

To execute a bash shell in the container:

```bash
docker exec -ti tflite bash
```

**Available tools in the container:**
- `benchmark_model` - TensorFlow Lite benchmark tool
- `label_image` - TensorFlow Lite image classification example
- TensorFlow Lite C/C++ libraries with GPU and XNNPACK delegates
- QNN delegate libraries (if built with QNN SDK support)

**Example usage:**
```bash
# Run benchmark on a TFLite model
docker exec -ti tflite benchmark_model --graph=/path/to/model.tflite

# Run label_image example
docker exec -ti tflite label_image --image=/path/to/image.jpg --model=/path/to/model.tflite
```
