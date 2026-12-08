# About The QIMSDK-Debian Docker Image

## Table of Contents

* [QIMSDK Docker Images](#Docker_images)
    * [qimsdk_build](#qimsdk_build)
    * [qimsdk_deploy_arm64](#qimsdk_deploy)
    * [qimsdk_deploy_py_arm64](#qimsdk_deploy_py)
* [Scripts](#Scripts)
    * [build.sh](#build.sh)
    * [env_setup.sh](#env_setup.sh)
    * [setup.sh](#setup.sh)
* [Workflow](#Workflow)
    * [How to build](#How_to_build)
    * [How to add new QCOM GStreamer plugin](#How_to_add_new_QCOM_GStreamer_plugin)
    * [Running the qimsdk deploy container](#Running_the_container)
      * [Setting up the platform](#Platform_model_file_and_folder_setup)
      * [How to run the qimsdk deploy container](#Run_the_qimsdk_device_deploy_container)
    * [Installing QAIRT inside the deploy container](#Installing_QAIRT_deploy)
    * [How to use the qimsdk-debian container](#Using_the_container)
    * [Adding custom user configurations to deploy container](#Adding_custom_user_configurations)
* [Important notes](#Important_notes)
    * [Mandatory model data folder naming convention and container mapping](#Model_data_folder_naming_convention_and_container_mapping)
    * [qimsdk-debian deploy container root user limitation](#Root_user_limitation)

<div id="Docker_images">

## QIMSDK Docker Images

Three possible QIMSDK Docker images are provided:

- Build Image (qimsdk_build):
  - Based on Debian Trixie
  - Matches the host architecture
  - Handles GStreamer multimedia framework compilation

- Deploy Image (qimsdk_deploy_arm64):
  - Based on Debian Trixie
  - Specifically for ARM64 architecture
  - Contains only the necessary runtime components for target devices
This separation allows for efficient development on the host system while ensuring proper deployment to ARM64-based target devices.

- Python Deploy Image (qimsdk_deploy_py_arm64):
  - Based on qimsdk_deploy_arm64
  - Specifically for ARM64 architecture
  - Contains only the necessary runtime components for target devices
  - Includes Python support for gst python apps execution

<div id="qimsdk_build">

### qimsdk_build (based on host architecture)

    1. Start from Debian Trixie
    2. Add deb-src for everything
    3. Install build time dependencies, needed for qimsdk src compilation
    4. Create deploy and prebuilt directories to install binaries to be propagated to deploy image
    5. Create qimsdk build directory and logs directory
    6. Set up download directory and download open-source projects which need to be patched
    7. Setup Tensorflow Lite 2.20
    8. Fetch meta layers with patches needed
    9. Fetch and install QNP release
    10. Fetch open-source camera-service repo needed to enable camera functionality
    11. Fetch QCOM gst source code from github
    12. Fetch QCOM solutions-microservices code needed for qimsdk microservices apps
    13. Copy build and install scripts to build image
    14. Source container helper scripts from bashrc
    15. Copy tflite headers and libs using qimsdk-copy-tf-lite-headers-to-sysroot
    16. Apply patches to open-source projects which need to be patched
    17. Call incremental build function which builds open-source and QCOM GStreamer plugins

<div id="qimsdk_deploy">

### qimsdk_deploy_arm64 (based on arm64 architecture)

    1. Start from base debian:trixie image
    2. Install runtime dependency Open Source packages to deploy image
    3. Add QCOM PPA and install QCOM dependencies
    4. Add qimsdk user
    5. Copy built binaries from QIMSDK Build Image
    6. Copy deb packages to device image
    7. Install deb packages to deploy image and remove the directory after install
    8. Add environment variables

<div id="qimsdk_deploy_py">

### qimsdk_deploy_py_arm64 (based on arm64 architecture)

    1. Start from qimsdk_deploy_arm64 image
    2. Install needed apt dependencies
    3. Install needed pip dependencies

<div id="Scripts">

## Scripts

The functions inside these scripts are generally for building and maintaining the docker images.

<div id="build.sh">

### build.sh

Handles the compilation and installation of open-source and QCOM GStreamer plugins.

- qimsdk-cmake-configure - Configures a CMake project with security-hardened flags and custom build options
- qimsdk-cmake-compile - Compiles a configured CMake target with logging
- qimsdk-cmake-install - Installs CMake build artifacts to debug and deployment directories
- qimsdk-debian-rules-build - Wrapper function that calls configure, compile and install for projects, which need to be built using debian/rules
- qimsdk-cmake-build - Wrapper function that calls configure, compile and install for CMake projects
- qimsdk-debian-rules-build-\<name-of-project\> - Builds specific open-source component with custom configuration
- qimsdk-debian-rules-clean-\<name-of-project\> - Cleans build directory for specific open-source component
- qimsdk-cmake-build-camera-service - Build and install open-source project needed in order to enable camera functionality.
- qimsdk-cmake-build-qimsdk-base - Builds and installs **only** the base QCOM GStreamer plugins that all the others depend on (`-DENABLE_GST_PLUGIN_BASE=ON`). This is a separate CMake configuration of the same `qimsdk/` source tree, reached through a `qimsdk-base` symlink, so that it gets its own build directory and its headers are installed before the dependent plugins are compiled. **This must be run before qimsdk-cmake-build-qimsdk on a clean tree.**
- qimsdk-cmake-build-qimsdk - Builds a list of QCOM GStreamer plugins in parallel. If one wishes to add a new GStreamer plugin to build using CMake, simply add the plugin directory name under qimsdk/ source dir to the list.
- qimsdk-cmake-clean-qimsdk-base - Removes the qimsdk-base build directory and the `qimsdk-base` source symlink. It only ever unlinks the symlink, so the `qimsdk/` sources behind it are never touched.
- qimsdk-incremental-build - Main entry point that builds all GStreamer components in sequence with success reporting. Also calls qimsdk-cmake-build-qimsdk-base followed by qimsdk-cmake-build-qimsdk, to build qimsdk.

<div id="env_setup.sh">

### env_setup.sh

env_setup.sh is a script which sources all other scripts inside scripts dir inside build image environment.

<div id="setup.sh">

### setup.sh

Handles patching, library propagation, and dependency management for GStreamer plugins and TensorFlow Lite components.

- qimsdk-apply-patch - A wrapper for git am command that applies patch files
- qimsdk-apply-patches - Master wrapper that calls functions to apply patches to all required open-source projects
- qimsdk-apply-patches-\<open-source-project\> - Applies patches specifically to targeted open source package
- qimsdk-copy-tf-lite-headers-to-sysroot - Copies all necessary headers to the sysroot while maintaining proper directory structure

<div id="Workflow">

## Workflow

<div id="How_to_build">

### How to build

Building the qimsdk_deploy_arm64 image: minimal set of runtime binaries needed to execute gst use-cases are available in this image.

```bash
docker build \
  --build-arg QIMSDK_ARG_QNP_VERSION=<version, e.g. 2.47.0.260601> \
  --build-arg QIMSDK_ARG_CAMERA_SERVICE_TAG=<camera-service-commit-id> \
  --build-arg QIMSDK_ARG_GST_PLUGINS_TAG=<gstreamer-plugins-commit-id> \
  --build-arg QIMSDK_ARG_SOLUTIONS_MICROSERVICES_TAG=<solutions-microservices-tag> \
  --build-arg QIMSDK_ARG_GST_QTI_OSS_PATCHES_TAG=<gst-qti-oss-patches-tag> \
  --build-arg QIMSDK_ARG_META_AI_TAG=<optional-meta-ai-branch-tag-or-commit> \
  --build-arg QIMSDK_ARG_META_QCOM_TAG=<optional-meta-qcom-branch-tag-or-commit> \
  --build-arg QIMSDK_ARG_MAX_JOBS=<optional_max_cpu_threads> \
  --target qimsdk_deploy_arm64 \
  -t <desired-image-name> .
```
#### An example with concrete values:

```bash
docker build \
  --build-arg QIMSDK_ARG_QNP_VERSION=2.47.0.260601 \
  --build-arg QIMSDK_ARG_CAMERA_SERVICE_TAG=abc123def456 \
  --build-arg QIMSDK_ARG_GST_PLUGINS_TAG=789xyz456uvw \
  --target qimsdk_deploy_arm64 \
  -t my-qimsdk-image .
```

#### If user would like to build deploy image with gst python apps support:

```bash
docker build \
  --build-arg QIMSDK_ARG_QNP_VERSION=2.47.0.260601 \
  --build-arg QIMSDK_ARG_CAMERA_SERVICE_TAG=abc123def456 \
  --build-arg QIMSDK_ARG_GST_PLUGINS_TAG=789xyz456uvw \
  --target qimsdk_deploy_py_arm64 \
  -t my-qimsdk-image-py .
```

#### Notes:

- QIMSDK_ARG_QNP_VERSION: Controls the QAIRT SDK version. If omitted, QNN and SNPE plugins will be disabled.
- QIMSDK_ARG_CAMERA_SERVICE_TAG: Should match the exact commit ID or tag of the camera-service repository.
- QIMSDK_ARG_GST_PLUGINS_TAG: Should point to the desired commit ID or tag for the IM SDK (GStreamer plugins) sources.
- QIMSDK_ARG_SOLUTIONS_MICROSERVICES_TAG: Should point to the desired commit ID or tag for the solution microservices sources.
- QIMSDK_ARG_GST_QTI_OSS_PATCHES_TAG: Should point to the desired commit ID or tag for the repo containing gst QTI open source patches.
- QIMSDK_ARG_META_AI_TAG: Optional: Branch, tag or full commit ID of the meta-ai repository. Default: main.
- QIMSDK_ARG_META_QCOM_TAG: Optional: Branch, tag or full commit ID of the meta-qcom repository. Default: master (meta-qcom has no main branch).
- QIMSDK_ARG_MAX_JOBS: Optional: Should specify the maximum number of CPU threads to be used for building, if desired. Valid values: 1 - $(nproc).

This ensures all components are pinned to reproducible versions during the image build.

<div id="How_to_add_new_QCOM_GStreamer_plugin">

### How to add a new QCOM GStreamer plugin

***NOTE: Adding a new QCOM GStreamer plugin to the qimsdk-cmake-build-qimsdk function***

1. Add source code and top-level CMakeLists.txt file in Project Directory.
  - Project Directory Name should be same as project name.
  - It is recommended to add projects as subdirectiories of /mnt/work/src/qimsdk
  - Example: /mnt/work/src/qimsdk/\<Project-Directory-Name\>

2. Add in top level CMakeLists.txt file option (with default value OFF) to add as subdirectory \<Project-Directory-Name\>

3. For new project to be compiled automatically during `qimsdk-incremental-build`, newly created option from last step needs to be added to "qimsdk-cmake-build-qimsdk" with value ON in /mnt/work/scripts/build.sh

```bash
# Incremental build all qimsdk src
function qimsdk-cmake-build-qimsdk() {
...
...
...
        `-DENABLE_GST_PLUGIN_<plugin name>=ON `
...
...
...
        print-green "${FUNCNAME} completed successfully!"
}
```

> **Note:** The base QCOM GStreamer plugins are expected **not** to be built by `qimsdk-cmake-build-qimsdk`; They are built separately and beforehand by `qimsdk-cmake-build-qimsdk-base`, which configures the same source tree in its own build directory so the base headers are installed before the dependent plugins compile.
>
> Consequently, when building by hand on a clean tree, run both, in this order:
>
> ```bash
> qimsdk-cmake-build-qimsdk-base
> qimsdk-cmake-build-qimsdk
> ```
>
> `qimsdk-incremental-build` already performs both steps in the correct order.

<div id="Running_the_container">

### Running the qimsdk deploy container

In order to run the qimsdk container with GStreamer functionalities inside, please make use of the qimsdk arm64 deploy image built earlier and specify the 'host' network mode.

Any required platform resources like GPU, DSP, video device nodes and any other system folders/volumes need to be propagated and explicitly exposed to the Docker container.

This is achieved with the help of:

* uploading a matching target-specfic CDI file;
* creating all of the required target folders used for the local model data storage;
* uploading the model-specific data accordingly;
* setting the appropriate target model data file and folder access permissions;
* listing the model-specific platform to container folder/volume mappings in the container run command.

A few of these platform device/folder/volume bindings are specified through CDI files - one for each supported target platform and OS combination.

> **Note:** CDI files are located in: qimsdk-debian/cdi/\<hardware\>-\<platform\>-qimsdk.json;

The CDI file needed for a specific hardware platform needs to be copied to the /etc/cdi/ directory on the target device storage.

Please create this directory first, if it does not exist as follows:

```bash
sudo mkdir -p /etc/cdi
sudo chmod 755 /etc/cdi
```

<div id="Platform_model_file_and_folder_setup">

### Platform model file and folder setup
The following directories must be created under the user’s home directory to store test files:

> **Note:** The `HOME` directory depends on the target platform OS:
> - `/root` on Qualcomm QLI platforms
> - `/home/ubuntu` on Qualcomm Ubuntu platforms

Set the root path for the user content by exporting the following environment variable in a platform terminal:

```bash
# For any platform — content stored under ${HOME}/Downloads/qimsdk_samples, independent of the OS type
export QIMSDK_USER_CONTENTS_ROOT="${HOME}/Downloads/qimsdk_samples"
```

Then create the required directories:

```bash
mkdir -p ${QIMSDK_USER_CONTENTS_ROOT}
mkdir -p ${QIMSDK_USER_CONTENTS_ROOT}/media
mkdir -p ${QIMSDK_USER_CONTENTS_ROOT}/models
mkdir -p ${QIMSDK_USER_CONTENTS_ROOT}/labels
mkdir -p ${QIMSDK_USER_CONTENTS_ROOT}/configs
```

Apply the correct permissions to each directory and its contents.
```bash
# media
find ${QIMSDK_USER_CONTENTS_ROOT}/media/ -type d -exec chmod 777 {} \;
find ${QIMSDK_USER_CONTENTS_ROOT}/media/ -type f -exec chmod 644 {} \;

# models
find ${QIMSDK_USER_CONTENTS_ROOT}/models/ -type d -exec chmod 777 {} \;
find ${QIMSDK_USER_CONTENTS_ROOT}/models/ -type f -exec chmod 644 {} \;

# labels
find ${QIMSDK_USER_CONTENTS_ROOT}/labels/ -type d -exec chmod 777 {} \;
find ${QIMSDK_USER_CONTENTS_ROOT}/labels/ -type f -exec chmod 644 {} \;

# configs
find ${QIMSDK_USER_CONTENTS_ROOT}/configs/ -type d -exec chmod 777 {} \;
find ${QIMSDK_USER_CONTENTS_ROOT}/configs/ -type f -exec chmod 644 {} \;
```

**Before running the arm64 deploy container, please upload your models and model-specific data into these newly created platform model data folders.**

#### Talos (QCS615) Video node configuration
An additional step is required for Talos (qcs615) to configure the video node, as it uses an upstream video driver. This upstream driver can assign any device node between /dev/video0 and /dev/video28.

***Run the following command to list the video devices:***

```bash
v4l2-ctl --list-devices
```
***Example:***

```bash
Qualcomm Venus video decoder (plat:aa00000.video-codec:dec):
    /dev/video2

Qualcomm Venus video encoder (plat:aa00000.video-codec:enc):
    /dev/video3
```

Identify the relevant device nodes and add them to the cdi.json file that has been deployed to the target system.

```json
    "deviceNodes": [
    ...
          },
          {
            "path": "/dev/video2",
            "uid": 0,
            "gid": 44
          },
          {
            "path": "/dev/video3",
            "uid": 0,
            "gid": 44
          },
          {
    ...
```

<div id="Run_the_qimsdk_device_deploy_container">

### How to run the qimsdk device deploy container

> **Note:** If your platform and OS combo do not support adb connectivity, please use the onboard Ethernet/WLAN network to access the device over ssh and adapt the execution of the commands listed below accordingly.

First, set the `QIMSDK_USER_CONTENTS_ROOT` environment variable to match where your media, models, labels and configs are stored on the target device (if not done already):

```bash
# For any platform — content stored under ${HOME}/Downloads/qimsdk_samples, independent of the OS type
export QIMSDK_USER_CONTENTS_ROOT="${HOME}/Downloads/qimsdk_samples"
```

Then push the CDI file and run the container.

```bash
adb push qimsdk-debian/cdi/<hardware>-<platform>-qimsdk.json /etc/cdi/qimsdk.json
```

>**Note:** When the `QIMSDK_USER_CONTENTS_ROOT` environment variable value is `/root` or `/home/ubuntu`** (the model content shall be mounted into the `${HOME}` folder inside the container).

>**Note:** Please ensure the target device filesystem has the "${HOME}/Downloads/qimsdk_samples" folder already created and accessible and the model content is placed inside.

Push the deploy Docker image to the device and load it

```bash
export QIMSDK_DEVICE_TEST_PATH="<target_device_path>"
export QIMSDK_DOCKER_IMAGE="<path_to_docker_image_file>"
adb shell mkdir -p "${QIMSDK_DEVICE_TEST_PATH}"
adb push "${QIMSDK_DOCKER_IMAGE}" "${QIMSDK_DEVICE_TEST_PATH}/${QIMSDK_DOCKER_IMAGE}"
adb shell docker load -i "${QIMSDK_DEVICE_TEST_PATH}/${QIMSDK_DOCKER_IMAGE}"
```
>**Note:** If Weston or any Wayland client applications are expected to run on the target device or inside the container, the `XDG_RUNTIME_DIR` environment variable must be defined before starting the container.

>**Note:** The examples below assume that `XDG_RUNTIME_DIR` points to the
runtime directory where the active Wayland, PulseAudio and PipeWire sockets
are available (for example `/run/user/1000` on Debian/Ubuntu or `/run` on QLI).

If a different runtime directory location is used, `XDG_RUNTIME_DIR` must be
updated accordingly and the required runtime sockets must be made available
under that location. The container bind mounts use the paths below directly:

```bash
-v ${XDG_RUNTIME_DIR}/${WAYLAND_DISPLAY}:/run/wayland-0
-v ${XDG_RUNTIME_DIR}/pulse/native:/run/pulse/native
-v ${XDG_RUNTIME_DIR}/pipewire/pipewire-0:/run/pipewire/pipewire-0
```

The following paths are expected to exist under the directory referenced by
`XDG_RUNTIME_DIR`:

```text
${XDG_RUNTIME_DIR}/${WAYLAND_DISPLAY}
${XDG_RUNTIME_DIR}/pulse/native
${XDG_RUNTIME_DIR}/pipewire/pipewire-0
```

Example:

```bash
export XDG_RUNTIME_DIR=/tmp/qimsdk-runtime

mkdir -p ${XDG_RUNTIME_DIR}/pulse
mkdir -p ${XDG_RUNTIME_DIR}/pipewire

ln -sf /run/user/1000/wayland-0 \
       ${XDG_RUNTIME_DIR}/wayland-0

ln -sf /run/user/1000/pulse/native \
       ${XDG_RUNTIME_DIR}/pulse/native

ln -sf /run/user/1000/pipewire/pipewire-0 \
       ${XDG_RUNTIME_DIR}/pipewire/pipewire-0
```

Missing or incorrectly configured paths will prevent Wayland, PulseAudio and
PipeWire clients inside the container from connecting to the corresponding
host services, resulting in unavailable display and/or audio functionality.

Verify the required runtime sockets before starting the container:

```bash
ls -lah ${XDG_RUNTIME_DIR}/${WAYLAND_DISPLAY}
ls -lah ${XDG_RUNTIME_DIR}/pulse/native
ls -lah ${XDG_RUNTIME_DIR}/pipewire/pipewire-0
```

The container startup command can then continue to use
`${XDG_RUNTIME_DIR}` exactly as shown in the examples below.

Now run the deploy Docker container

```bash
export XDG_RUNTIME_DIR="/run/user/$(id -u)" # for Ubuntu/Debian
export XDG_RUNTIME_DIR="/run" # for QLI

# Determine the Wayland display socket
ls "${XDG_RUNTIME_DIR}"/wayland-*

export WAYLAND_DISPLAY="wayland-<display number>"
export QIMSDK_CONTAINER_HOME="/home/qimsdk"
adb shell docker run -it -d --net host \
  --device qualcomm.com/device=qimsdk \
  -v ${XDG_RUNTIME_DIR}/${WAYLAND_DISPLAY}:/run/wayland-0 \
  -v ${XDG_RUNTIME_DIR}/pulse/native:/run/pulse/native \
  -v ${XDG_RUNTIME_DIR}/pipewire/pipewire-0:/run/pipewire/pipewire-0 \
  -v ${HOME}/Downloads/qimsdk_samples:${QIMSDK_CONTAINER_HOME}/Downloads/qimsdk_samples \
  -h qimsdk --name qimsdk <desired-image-name>
```

<div id="Installing_QAIRT_deploy">

### Installing QAIRT inside the deploy container

The deploy image ships the QAIRT installer library at `/usr/local/lib/qairt-install.sh`. It provides a single function, `qairt_install`, which installs the QAIRT runtime libraries and Hexagon DSP skels without headers. It is written for POSIX `sh` (dash), so it works under `/bin/sh`.

Notes:
- Run as root only. The `qimsdk` user cannot install packages.
- `wget` and `unzip` are installed on demand with `apt-get install -y` if missing, so the image does not ship them. This needs network access to the Debian mirrors.
- The image sets `ENV=/usr/local/lib/qairt-install.sh`, so interactive `/bin/sh` root sessions have `qairt_install` available.
- Non-interactive use must source the library first.

Interactive root shell:

```bash
docker exec -u root -it qimsdk dash
qairt_install <QAIRT_VERSION>
```

Non-interactive (single command):

```bash
docker exec -u root qimsdk sh -c '. /usr/local/lib/qairt-install.sh && qairt_install <QAIRT_VERSION>'
```

Example:

```bash
docker exec -u root qimsdk sh -c '. /usr/local/lib/qairt-install.sh && qairt_install 2.47.0.260601'
```

Optional argument: a second positional argument sets the install prefix for runtime libraries and DSP skels (default `/usr`), for example `qairt_install <QAIRT_VERSION> /opt/qairt`. Headers always install to `/usr/include`. The download scratch dir is `${QIMSDK_DOWNLOAD_DIR}/qairt` when that variable is set, otherwise `/tmp/qairt-download`. The headers-included variant `qairt_install_dev` is used by the build image only.

<div id="Using_the_container">

### How to use the qimsdk-debian container

To execute a bash shell in container, run the following command:

```bash
docker exec -it qimsdk bash
```

<div id="Adding_custom_user_configurations">

### Adding custom user configurations to the deploy container

If qimsdk-debian deploy container user wants to use extra devices or volumes, those can be added to the CDI file.

One such example is when a USB Camera is attached to the target device, and the user would like to use it from inside the deploy container:

***These steps need to be run inside a device terminal:***

```bash
# After attaching USB Camera, v4l devices /dev/video2 and /dev/video3 appear on platform
$ ls -lah /dev/video*
crw-rw---- 1 root video 81, 2 Sep 17 14:22 /dev/video0
crw-rw---- 1 root video 81, 3 Sep 17 14:22 /dev/video1
crw-rw---- 1 root video 81, 2 Sep 17 14:22 /dev/video2
crw-rw---- 1 root video 81, 3 Sep 17 14:22 /dev/video3
crw-rw---- 1 root video 81, 2 Sep 17 14:22 /dev/video32
crw-rw---- 1 root video 81, 3 Sep 17 14:22 /dev/video33

# Which exactly are the new v4l device nodes to appear can be easily verified by unplugging the USB
#    Camera and running the command once again. Here we can see that they are /dev/video2 and /dev/video3:
$ ls -lah /dev/video*
crw-rw---- 1 root video 81, 2 Sep 17 14:22 /dev/video0
crw-rw---- 1 root video 81, 3 Sep 17 14:22 /dev/video1
crw-rw---- 1 root video 81, 2 Sep 17 14:22 /dev/video32
crw-rw---- 1 root video 81, 3 Sep 17 14:22 /dev/video33

# Add following lines to the /etc/cdi/qimsdk.json file in the deviceNodes section using an editor of choice:
vi /etc/cdi/qimsdk.json
```

```json
{
    "deviceNodes": [
    ...
          },
          {
            "path": "/dev/video2",
            "uid": 0,
            "gid": 44
          },
          {
            "path": "/dev/video3",
            "uid": 0,
            "gid": 44
          },
          {
    ...
```

Another example is when the Docker container has to be instantiated using a user UID other than 1000 (when working with Ubuntu based platform images). In such cases, you must complete the steps below in order to ensure correct functionality:

***These steps need to be run inside device shell***

```bash
# Locate the device SoC machine identifier
$ cat /sys/devices/soc0/machine
QCS9075
```

***These steps need to be run inside the qimsdk-debian source tree***

```bash
# Locate the matching CDI json file for the reported machine and Ubuntu image flavor identifiers
$ ls cdi | grep -iE QCS9075 | grep desktop
qcs9075_ubuntu_26.04_desktop_qimsdk.json
qcs9075_ubuntu_desktop_qimsdk.json
```

```bash
# Scan the required CDI json file of interest for any /run/user/1000 entries and edit these by
# replacing the default user identifier with the desired one, for example:
vi cdi/qcs9075_ubuntu_desktop_qimsdk.json
```

```json
          {
            "hostPath": "/run/user/1001/wayland-1",
            "containerPath": "/run/wayland-1",
            "options": [
              "rbind",
              "rw"
            ]
          },
          {
            "hostPath": "/run/user/1001/pulse/native",
            "containerPath": "/run/pulse/native",
            "options": [
              "rbind",
              "rw"
            ]
          },
```

```bash
# Scan the required CDI json file of interest for any '"gid": 1000' entries and edit these by
# replacing the default gid identifier with the desired one, for example:
vi cdi/qcs9075_ubuntu_desktop_qimsdk.json
```

```json
          {
            "path": "/dev/dri/renderD128",
            "fileMode": 0660,
            "uid": 0,
            "gid": 1001
          },
          {
            "path": "/dev/dma_heap/qcom,system",
            "fileMode": 0660,
            "uid": 0,
            "gid": 1001
          },
          {
            "path": "/dev/dma_heap/system",
            "fileMode": 0660,
            "uid": 0,
            "gid": 1001
          },
          {
            "path": "/dev/fastrpc-cdsp",
            "fileMode": 0660,
            "uid": 0,
            "gid": 1001
          },
          {
            "path": "/dev/fastrpc-cdsp-secure",
            "fileMode": 0660,
            "uid": 0,
            "gid": 1001
          },
          {
            "path": "/dev/fastrpc-cdsp1",
            "fileMode": 0660,
            "uid": 0,
            "gid": 1001
          },
          {
            "path": "/dev/fastrpc-cdsp1-secure",
            "fileMode": 0660,
            "uid": 0,
            "gid": 1001
          }
```

Save the file when ready and upload to the target device.

```bash
# After that's done, the container needs to be removed and a new one needs to be run, if already running
docker rm -f qimsdk
docker run -it -d --net host --device qualcomm.com/device=qimsdk -h qimsdk --name qimsdk <desired-image-name>
```

<div id="Important_notes">

## Important notes

<div id="Model_data_folder_naming_convention_and_container_mapping">

### Mandatory model data folder naming convention and container mapping

* The platform model folder naming and layout must follow the structure defined in the [#Setting up the platform](#Platform_model_file_and_folder_setup) section!

> **Important Notice:** Any deviation from this exact folder layout and folder naming convention might result in your models failing to be correctly identified, located, loaded and utilized due to a potential violation of any target device SELinux policy restrictions in place!

<div id="Root_user_limitation">

### qimsdk-debian deploy container root user limitation

* The qimsdk-debian device Docker container image is meant to be run only with the **qimsdk** user ID.

  However, due to the fact that the platform audio, display and camera sockets group ids are not constant and might change, an **entrypoint.sh** shell script has been introduced.

  This entrypoint.sh shell script is designed to check the group id of the above-listed sockets and adjust the respective access permissions inside the container.

  **In order to achieve this, the entrypoint.sh script has to be run as root initially and then run the main workload as the qimsdk user.**

  This is achieved with the help of an explicit gosu statement at the end of the entrypoint.sh script.

  Please note that the root shell is explicitly disabled when running:
  ```sh
  docker exec -it <container_id> bash
  ```
  due to a /root/.bash_aliases file, which is sourced when a bash shell is started and explicitly runs gosu to ensure the work is offloaded to the qimsdk user.
* The qimsdk-debian device Docker container **qimsdk** user is not part of the **sudo group** by design, hence lacking permissions to install any new packages, or make any root file system modifications for security concerns.

* Please keep in mind that starting the container without any explicit user setting could still allow you to log-in to a root shell in the container by using:
  ```bash
  docker exec -u root -it <container_id> bash --norc --noprofile
  ```
  or
  ```bash
  docker exec -u root -it <container_id> dash
  ```

  This behaviour is by-design, since docker exec starts a new process as root (daemon-launched) and
  bypasses the entrypoint script.

  Because dash does not source /root/.bash_aliases, nothing re-execs it as the qimsdk user and we stay as root.
