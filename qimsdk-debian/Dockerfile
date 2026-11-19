# QIMSDK Development Image
FROM debian:trixie-slim AS qimsdk_build

# Add deb-src for everything
RUN sed -Ei 's/^Types: deb$/Types: deb deb-src/'  /etc/apt/sources.list.d/debian.sources

# Add arm64 to dpkg
RUN dpkg --add-architecture arm64

# Enable Backports repo, grab mesa from there
RUN {                                                                                              \
        echo 'Types: deb deb-src';                                                                 \
        echo 'URIs: http://deb.debian.org/debian';                                                 \
        echo 'Suites: trixie-backports';                                                           \
        echo 'Components: main';                                                                   \
        echo 'Enabled: yes';                                                                       \
        echo 'Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg';                          \
    } > /etc/apt/sources.list.d/trixie-backports.sources                                        && \
    {                                                                                              \
        echo '# for binary packages built from these source packages, score the version from';     \
        echo '# Debian backports higher as to get hardware enabled or better hardware support';    \
        echo '';                                                                                   \
        echo 'Package: src:mesa:any';                                                              \
        echo 'Pin: release n=trixie-backports';                                                    \
        echo 'Pin-Priority: 900';                                                                  \
    } > /etc/apt/preferences.d/debian-backports.pref

# Packages installed for the native arch, needed to establish the debian/rules build system:
#   fakeroot git tar unzip ssh rsync bash-completion jq cmake android-tools-adb wget pipx
#   xz-utils gobject-introspection flex bison locales-all ninja-build gpg curl devscripts
#   debhelper crossbuild-essential-arm64 binutils-aarch64-linux-gnu pkgconf:arm64 libc6:arm64
#   libgcc-s1:arm64 libstdc++6:arm64

#  Python packages:               python-gi-dev python3.13-dev
#  Python wheel build frontend:   python3-build python3-venv

# build time dependencies, needed for qimsdk src compilation:
# qimsdk is not an apt package, its build dependencies needs to be installed manually
#   instead of doing it using 'apt-get build-dep'
#  GCC support libraries:         libc6:arm64 libgcc-s1:arm64 libstdc++6:arm64
#  gst-plugin-mlaconverter:       libeigen3-dev:arm64
#  gst-plugin-mlaclassification:  libcairo-dev:arm64
#  gst-plugin-mlmetaparser:       libjson-glib-dev:arm64
#  gst-plugin-msgbroker:          libmosquitto-dev:arm64
#  gst-plugin-overlay:            opencl-headers:arm64
#  gst-plugin-redissink:          libhiredis-dev:arm64
#  gst-plugin-rtspbin:            libgstrtspserver-1.0-dev:arm64
#  gst-plugin-restricted-zonedbg: libgstreamer-plugins-bad1.0-dev:arm64
#  gst-plugin-objtracker:         libeigen3-dev:arm64
#  App Builder SDK (cpp):         libyaml-cpp-dev:arm64

# build time dependencies, needed for fast-rpc compilation:
#  libyaml-dev:arm64, libbsd-dev:arm64

# build time dependencies, needed for camera-service compilation:
#  libprotobuf-dev:arm64, protobuf-compiler:arm64

# build time dependencies, needed for glimagesink compilation:
#  libgraphene-1.0-dev:arm64, libdrm-dev:arm64

# build time dependencies, needed for pyconfig.h generation:
#   libgdbm-dev, systemtap-sdt-dev, libdb-dev:arm64

# build time dependencies, needed for mk-build-deps generation:
#   equivs, devscripts

# build time dependencies, needed for gst-speaker-framing-doa-example compilation:
#   libpipewire-0.3-dev:arm64 libspa-0.2-dev:arm64

# Installing required apt packages
RUN DEBIAN_FRONTEND=noninteractive apt-get update                                               && \
    DEBIAN_FRONTEND=noninteractive TZ=Etc/UTC apt-get install -y --no-install-recommends           \
            fakeroot git tar unzip ssh rsync bash-completion jq cmake wget pipx xz-utils           \
            gobject-introspection flex bison locales-all ninja-build gpg curl devscripts equivs    \
            debhelper libprotobuf-dev:arm64 protobuf-compiler:arm64 crossbuild-essential-arm64     \
            binutils-aarch64-linux-gnu python-gi-dev python3.13-dev libgdbm-dev systemtap-sdt-dev  \
            pkgconf:arm64 libc6:arm64 libgcc-s1:arm64 libstdc++6:arm64                             \
            dpkg-dev libyaml-dev:arm64 libbsd-dev:arm64 libeigen3-dev:arm64                        \
            libgstrtspserver-1.0-dev:arm64 libmosquitto-dev:arm64 libcairo-dev:arm64               \
            libjson-glib-dev:arm64 libhiredis-dev:arm64 libgstreamer-plugins-bad1.0-dev:arm64      \
            libdrm-dev:arm64 libgraphene-1.0-dev:arm64 opencl-headers:arm64 libdb-dev:arm64        \
            libyaml-cpp-dev:arm64 libpipewire-0.3-dev:arm64 libspa-0.2-dev:arm64                   \
            python3-build python3-venv                                                          && \
    apt-get build-dep -a arm64 -y gst-plugins-base1.0 gst-plugins-good1.0                       && \
    apt -y upgrade                                                                              && \
    apt-get autoremove -y                                                                       && \
    apt-get clean                                                                               && \
    rm -rf /var/lib/apt/lists* /var/tmp/*

# Set target sysroot for cross-compilation system
ENV QIMSDK_TARGET_SYSROOT="/"

# Set base directory
ENV QIMSDK_BASE_DIR=/mnt/work
ENV QIMSDK_TMP_DIR=${QIMSDK_BASE_DIR}/tmp
RUN mkdir -p ${QIMSDK_TMP_DIR}

# Add host-tools directory
ENV QIMSDK_HOST_TOOLS_DIR=${QIMSDK_BASE_DIR}/host-tools

# Add qimsdk install directory
ENV QIMSDK_INSTALL_DIR=${QIMSDK_BASE_DIR}/deploy
ENV QIMSDK_INSTALL_LIB_DIR=${QIMSDK_INSTALL_DIR}/usr/lib
RUN mkdir -p ${QIMSDK_INSTALL_LIB_DIR}

# Set up dirs used by fastrpc, comprising of skel binaries for each dsp version
ENV QIMSDK_V66_CDSP_DIR=${QIMSDK_INSTALL_DIR}/usr/share/qcom/v66
ENV QIMSDK_V68_CDSP_DIR=${QIMSDK_INSTALL_DIR}/usr/share/qcom/v68
ENV QIMSDK_V73_CDSP_DIR=${QIMSDK_INSTALL_DIR}/usr/share/qcom/v73
ENV QIMSDK_V75_CDSP_DIR=${QIMSDK_INSTALL_DIR}/usr/share/qcom/v75
RUN mkdir -p ${QIMSDK_V66_CDSP_DIR} ${QIMSDK_V68_CDSP_DIR} ${QIMSDK_V73_CDSP_DIR}                  \
        ${QIMSDK_V75_CDSP_DIR}

# Add qimsdk debug install directory
ENV QIMSDK_INSTALL_DEBUG_DIR=${QIMSDK_BASE_DIR}/deploy_dbg

# Add qimsdk python wheel build directory
ENV QIMSDK_PYTHON_WHEEL_BUILD_DIR=${QIMSDK_BASE_DIR}/python-wheel-build
RUN mkdir -p ${QIMSDK_PYTHON_WHEEL_BUILD_DIR}

# Add output directory for the Python wheels
ENV QIMSDK_WHEELS_DIR=${QIMSDK_BASE_DIR}/wheels
RUN mkdir -p ${QIMSDK_WHEELS_DIR}

# Add qimsdk build directory and logs directory
ENV QIMSDK_BUILD_DIR=${QIMSDK_BASE_DIR}/build
ENV QIMSDK_LOGS_DIR=${QIMSDK_BASE_DIR}/logs
RUN mkdir -p ${QIMSDK_BUILD_DIR}
RUN mkdir -p ${QIMSDK_LOGS_DIR}

# Set up download directory
ENV QIMSDK_DOWNLOAD_DIR=${QIMSDK_BASE_DIR}/downloads
RUN mkdir -p ${QIMSDK_DOWNLOAD_DIR}

# Add the Ubuntu QCOM PPA as source-only (safe to fetch source on Debian)
RUN install -d -m 0755 /etc/apt/keyrings                                                        && \
    curl -fsSL "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x33EF0ACBC6FE252590ABBAF21C70EB0C444248D7" | \
            gpg --dearmor -o /etc/apt/keyrings/qcom-ppa.gpg                                     && \
    echo "deb-src [signed-by=/etc/apt/keyrings/qcom-ppa.gpg] https://ppa.launchpadcontent.net/ubuntu-qcom-iot/qcom-ppa/ubuntu noble main" \
            > /etc/apt/sources.list.d/qcom-ppa-src.list

# Update and clean, fetch dma buf heap and GStreamer base, good, bad plugins and python3.13
RUN DEBIAN_FRONTEND=noninteractive apt-get update                                               && \
    cd ${QIMSDK_DOWNLOAD_DIR}                                                                   && \
    apt source gst-plugins-base1.0 gst-plugins-good1.0 gst-plugins-bad1.0 qcom-libdmabufheap       \
                python3.13                                                                      && \
    apt-get autoremove -y                                                                       && \
    apt-get clean                                                                               && \
    rm -rf /var/lib/apt/lists* /var/tmp/*

# Automatically save gst source package version and set up gst source directories
RUN GST_PLUGINS_BASE_VERSION=$(find ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-base*                       \
            -maxdepth 1 -type d | head -1 | sed 's/.*-//')                                      && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-base1.0-${GST_PLUGINS_BASE_VERSION} init          && \
    git config --global --add safe.directory                                                       \
            ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-base1.0-${GST_PLUGINS_BASE_VERSION}              && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-base1.0-${GST_PLUGINS_BASE_VERSION}                  \
            config --global user.name "username"                                                && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-base1.0-${GST_PLUGINS_BASE_VERSION}                  \
            config --global user.email "email"                                                  && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-base1.0-${GST_PLUGINS_BASE_VERSION}                  \
            add --all                                                                           && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-base1.0-${GST_PLUGINS_BASE_VERSION}                  \
            commit -m "Initial Plugins Base Commit"                                             && \
    echo "export GST_PLUGINS_BASE_VERSION=${GST_PLUGINS_BASE_VERSION}" >> /root/.bashrc

RUN GST_PLUGINS_GOOD_VERSION=$(find ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-good*                       \
            -maxdepth 1 -type d | head -1 | sed 's/.*-//')                                      && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-good1.0-${GST_PLUGINS_GOOD_VERSION} init          && \
    git config --global --add safe.directory                                                       \
            ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-good1.0-${GST_PLUGINS_GOOD_VERSION}              && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-good1.0-${GST_PLUGINS_GOOD_VERSION}                  \
            config --global user.name "username"                                                && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-good1.0-${GST_PLUGINS_GOOD_VERSION}                  \
            config --global user.email "email"                                                  && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-good1.0-${GST_PLUGINS_GOOD_VERSION}                  \
            add --all                                                                           && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-good1.0-${GST_PLUGINS_GOOD_VERSION}                  \
            commit -m "Initial Plugins Good Commit"                                             && \
    echo "export GST_PLUGINS_GOOD_VERSION=${GST_PLUGINS_GOOD_VERSION}" >> /root/.bashrc

# Disable the onnx GStreamer element in gst-plugins-bad1.0: upstream's own
#   -Donnx=disabled excludes arm64, so append our own at the end of the dh_auto_configure recipe
#   line instead
RUN GST_PLUGINS_BAD_VERSION=$(find ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-bad*                         \
            -maxdepth 1 -type d | head -1 | sed 's/.*-//')                                      && \
    (                                                                                              \
        cd ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-bad1.0-${GST_PLUGINS_BAD_VERSION}                 && \
        sed -i '/^\tdh_auto_configure --/ s/$/ -Donnx=disabled/' debian/rules                   && \
        sed -i '/libonnxruntime-dev/d' debian/control                                           && \
        sed -i '/libgstonnx\.so/d'     debian/rules                                             && \
        grep -qP '^\tdh_auto_configure --.*-Donnx=disabled' debian/rules                           \
    )                                                                                           && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-bad1.0-${GST_PLUGINS_BAD_VERSION} init            && \
    git config --global --add safe.directory                                                       \
            ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-bad1.0-${GST_PLUGINS_BAD_VERSION}                && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-bad1.0-${GST_PLUGINS_BAD_VERSION}                    \
            config --global user.name "username"                                                && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-bad1.0-${GST_PLUGINS_BAD_VERSION}                    \
            config --global user.email "email"                                                  && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-bad1.0-${GST_PLUGINS_BAD_VERSION}                    \
            add --all                                                                           && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-bad1.0-${GST_PLUGINS_BAD_VERSION}                    \
            commit -m "Initial Plugins Bad Commit"                                              && \
    echo "export GST_PLUGINS_BAD_VERSION=${GST_PLUGINS_BAD_VERSION}" >> /root/.bashrc

# Install gst-plugins-bad1.0's build-deps from the patched local debian/control via
#  mk-build-deps, so the Debian packaged onnxruntime is never pulled in,
#  qimsdk ships its own build and having both breaks dpkg-shlibdeps.
RUN GST_PLUGINS_BAD_VERSION=$(find ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-bad*                         \
            -maxdepth 1 -type d | head -1 | sed 's/.*-//')                                      && \
    DEBIAN_FRONTEND=noninteractive apt-get update                                               && \
    (                                                                                              \
        cd ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-bad1.0-${GST_PLUGINS_BAD_VERSION}                 && \
        mk-build-deps -i -r --host-arch arm64 -a arm64                                             \
            -t 'apt-get -y --no-install-recommends' debian/control                              && \
        rm -f gst-plugins-bad1.0-cross-build-deps_*.deb                                            \
            gst-plugins-bad1.0-cross-build-deps_*.changes                                          \
            gst-plugins-bad1.0-cross-build-deps_*.buildinfo                                        \
    )                                                                                           && \
    apt-get clean                                                                               && \
    rm -rf /var/lib/apt/lists* /var/tmp/*

# Install additional dependencies required by some gstreamer plugins: (NOTE: This needs to be done
#   separately, otherwise installation of these packages breaks.)
#   gst-plugin-msgbroker:          librdkafka-dev
RUN DEBIAN_FRONTEND=noninteractive apt-get update && apt-get install -y librdkafka-dev:arm64    && \
    apt-get clean                                                                               && \
    rm -rf /var/lib/apt/lists* /var/tmp/*

# Optional build argument for helping set max CPU thread utilization
ARG QIMSDK_ARG_MAX_JOBS
ENV QIMSDK_MAX_JOBS="${QIMSDK_ARG_MAX_JOBS}"

# Argument to enable onnxruntime workflows in build, onnx needs to be disabled by default for now
ARG QIMSDK_ARG_ONNXRUNTIME_COMPILATION="OFF"
ENV QIMSDK_ONNXRUNTIME_COMPILATION=${QIMSDK_ARG_ONNXRUNTIME_COMPILATION}

# Clone the yocto meta layers. The versions of tflite, litert and onnxruntime-qnn are taken from
#  their recipes in these layers, so qimsdk always follows the platform yocto.
ARG QIMSDK_ARG_META_QCOM_DISTRO_TAG
ENV QIMSDK_META_QCOM_DISTRO_DIR=${QIMSDK_DOWNLOAD_DIR}/meta-qcom-distro
ENV QIMSDK_TFLITE_PATCHES_DIR=${QIMSDK_META_QCOM_DISTRO_DIR}/recipes-ml/tflite/files/tflite
RUN mkdir -p ${QIMSDK_META_QCOM_DISTRO_DIR}                                                     && \
    git -C ${QIMSDK_META_QCOM_DISTRO_DIR} init                                                  && \
    git -C ${QIMSDK_META_QCOM_DISTRO_DIR}                                                          \
            remote add origin https://github.com/qualcomm-linux/meta-qcom-distro.git            && \
    git -C ${QIMSDK_META_QCOM_DISTRO_DIR} fetch --depth 1 origin                                   \
            "${QIMSDK_ARG_META_QCOM_DISTRO_TAG:-main}"                                          && \
    git -C ${QIMSDK_META_QCOM_DISTRO_DIR} checkout FETCH_HEAD

ARG QIMSDK_ARG_META_AI_TAG
ENV QIMSDK_META_AI_DIR=${QIMSDK_DOWNLOAD_DIR}/meta-ai
ENV QIMSDK_LITERT_PATCHES_DIR=${QIMSDK_META_AI_DIR}/recipes-ml/litert/files
RUN mkdir -p ${QIMSDK_META_AI_DIR}                                                              && \
    git -C ${QIMSDK_META_AI_DIR} init                                                           && \
    git -C ${QIMSDK_META_AI_DIR}                                                                   \
            remote add origin https://github.com/qualcomm-linux/meta-ai.git                     && \
    git -C ${QIMSDK_META_AI_DIR} fetch --depth 1 origin                                            \
            "${QIMSDK_ARG_META_AI_TAG:-main}"                                                   && \
    git -C ${QIMSDK_META_AI_DIR} checkout FETCH_HEAD

ARG QIMSDK_ARG_META_QCOM_TAG
ENV QIMSDK_META_QCOM_DIR=${QIMSDK_DOWNLOAD_DIR}/meta-qcom
ENV QIMSDK_ONNXRUNTIME_QNN_PATCHES_DIR=${QIMSDK_META_QCOM_DIR}/dynamic-layers/ai/recipes-ml/onnxruntime-qnn/files
RUN [ "${QIMSDK_ONNXRUNTIME_COMPILATION}" = "OFF" ]                                           || { \
        mkdir -p ${QIMSDK_META_QCOM_DIR}                                                        && \
        git -C ${QIMSDK_META_QCOM_DIR} init                                                     && \
        git -C ${QIMSDK_META_QCOM_DIR}                                                             \
                remote add origin https://github.com/qualcomm-linux/meta-qcom.git               && \
        git -C ${QIMSDK_META_QCOM_DIR} fetch --depth 1 origin                                      \
                "${QIMSDK_ARG_META_QCOM_TAG:-master}"                                           && \
        git -C ${QIMSDK_META_QCOM_DIR} checkout FETCH_HEAD;                                        \
    }

# Copy only setup.sh (recipe version helpers) so other script changes don't invalidate the clone
#  layers, which could cost long time
ENV QIMSDK_SCRIPTS=${QIMSDK_BASE_DIR}/scripts/
COPY scripts/setup.sh ${QIMSDK_SCRIPTS}/setup.sh

# Clone Tensorflow Lite at the version of the tensorflow-lite recipe and apply its patches
ENV QIMSDK_TF_SRC_DIR=${QIMSDK_DOWNLOAD_DIR}/tensorflow
RUN QIMSDK_TF_LITE_VERSION=$(bash ${QIMSDK_SCRIPTS}/setup.sh qimsdk-get-recipe-version             \
            tensorflow-lite ${QIMSDK_META_QCOM_DISTRO_DIR})                                     && \
    QIMSDK_TF_LITE_MAJOR=$(echo ${QIMSDK_TF_LITE_VERSION} | cut -d . -f 1)                      && \
    QIMSDK_TF_LITE_MINOR=$(echo ${QIMSDK_TF_LITE_VERSION} | cut -d . -f 2)                      && \
    QIMSDK_TF_LITE_PATCH=$(echo ${QIMSDK_TF_LITE_VERSION} | cut -d . -f 3)                      && \
    [ -d ${QIMSDK_TFLITE_PATCHES_DIR}/${QIMSDK_TF_LITE_MAJOR}.${QIMSDK_TF_LITE_MINOR} ]       || { \
        echo "No tflite patches for ${QIMSDK_TF_LITE_VERSION} in ${QIMSDK_TFLITE_PATCHES_DIR}";    \
        exit 1;                                                                                    \
    }                                                                                           && \
    echo "Using tensorflow-lite ${QIMSDK_TF_LITE_VERSION}"                                      && \
    echo "export QIMSDK_TF_LITE_MAJOR=${QIMSDK_TF_LITE_MAJOR}" >> /root/.bashrc                 && \
    echo "export QIMSDK_TF_LITE_MINOR=${QIMSDK_TF_LITE_MINOR}" >> /root/.bashrc                 && \
    echo "export QIMSDK_TF_LITE_PATCH=${QIMSDK_TF_LITE_PATCH}" >> /root/.bashrc                 && \
    git config --global pack.threads "${QIMSDK_ARG_MAX_JOBS:-$(nproc)}"                         && \
    git config --global http.postBuffer 157286400                                               && \
    mkdir -p ${QIMSDK_TF_SRC_DIR}                                                               && \
    git -C ${QIMSDK_TF_SRC_DIR} init                                                            && \
    git -C ${QIMSDK_TF_SRC_DIR}                                                                    \
            remote add origin https://github.com/tensorflow/tensorflow.git                      && \
    git -C ${QIMSDK_TF_SRC_DIR} fetch --depth 1 origin v${QIMSDK_TF_LITE_VERSION}               && \
    git -C ${QIMSDK_TF_SRC_DIR} checkout FETCH_HEAD                                             && \
    git -C ${QIMSDK_TF_SRC_DIR}                                                                    \
            am ${QIMSDK_TFLITE_PATCHES_DIR}/0*                                                  && \
    git -C ${QIMSDK_TF_SRC_DIR}                                                                    \
            am ${QIMSDK_TFLITE_PATCHES_DIR}/${QIMSDK_TF_LITE_MAJOR}.${QIMSDK_TF_LITE_MINOR}/0*

# Clone LiteRT at the version of the litert recipe and apply its patches
ENV QIMSDK_LITERT_SRC_DIR=${QIMSDK_DOWNLOAD_DIR}/litert
RUN QIMSDK_LITERT_VERSION=$(bash ${QIMSDK_SCRIPTS}/setup.sh qimsdk-get-recipe-version              \
            litert ${QIMSDK_META_AI_DIR})                                                       && \
    LITERT_MAJOR_VERSION=$(echo ${QIMSDK_LITERT_VERSION} | cut -d . -f 1)                       && \
    LITERT_MINOR_VERSION=$(echo ${QIMSDK_LITERT_VERSION} | cut -d . -f 2)                       && \
    LITERT_PATCH_VERSION=$(echo ${QIMSDK_LITERT_VERSION} | cut -d . -f 3)                       && \
    echo "Using litert ${QIMSDK_LITERT_VERSION}"                                                && \
    echo "export LITERT_MAJOR_VERSION=${LITERT_MAJOR_VERSION}" >> /root/.bashrc                 && \
    echo "export LITERT_MINOR_VERSION=${LITERT_MINOR_VERSION}" >> /root/.bashrc                 && \
    echo "export LITERT_PATCH_VERSION=${LITERT_PATCH_VERSION}" >> /root/.bashrc                 && \
    mkdir -p ${QIMSDK_LITERT_SRC_DIR}                                                           && \
    git -C ${QIMSDK_LITERT_SRC_DIR} init                                                        && \
    git -C ${QIMSDK_LITERT_SRC_DIR}                                                                \
            remote add origin https://github.com/google-ai-edge/LiteRT.git                      && \
    git -C ${QIMSDK_LITERT_SRC_DIR} fetch --depth 1 origin v${QIMSDK_LITERT_VERSION}            && \
    git -C ${QIMSDK_LITERT_SRC_DIR} checkout FETCH_HEAD                                         && \
    git -C ${QIMSDK_LITERT_SRC_DIR} submodule update --init --recursive --depth 1               && \
    git -C ${QIMSDK_LITERT_SRC_DIR} am ${QIMSDK_LITERT_PATCHES_DIR}/0*.patch

# Clone onnxruntime-qnn at the version of the onnxruntime-qnn recipe and apply its patches. It is
#  cloned before onnx and onnxruntime because its cmake/deps.txt declares the versions of those it
#  was validated against, which are used to clone the two below.
ENV QIMSDK_ONNXRUNTIME_QNN_SRC_DIR=${QIMSDK_DOWNLOAD_DIR}/onnxruntime-qnn
RUN [ "${QIMSDK_ONNXRUNTIME_COMPILATION}" = "OFF" ]                                           || { \
        QIMSDK_ONNXRUNTIME_QNN_VERSION=$(bash ${QIMSDK_SCRIPTS}/setup.sh                           \
                qimsdk-get-recipe-version onnxruntime-qnn ${QIMSDK_META_QCOM_DIR})              && \
        echo "Using onnxruntime-qnn ${QIMSDK_ONNXRUNTIME_QNN_VERSION}"                          && \
        mkdir -p ${QIMSDK_ONNXRUNTIME_QNN_SRC_DIR}                                              && \
        git -C ${QIMSDK_ONNXRUNTIME_QNN_SRC_DIR} init                                           && \
        git -C ${QIMSDK_ONNXRUNTIME_QNN_SRC_DIR}                                                   \
                remote add origin https://github.com/onnxruntime/onnxruntime-qnn                && \
        git -C ${QIMSDK_ONNXRUNTIME_QNN_SRC_DIR} fetch --depth 1 --no-tags origin                  \
                v${QIMSDK_ONNXRUNTIME_QNN_VERSION}                                              && \
        git -C ${QIMSDK_ONNXRUNTIME_QNN_SRC_DIR} checkout FETCH_HEAD                            && \
        git -C ${QIMSDK_ONNXRUNTIME_QNN_SRC_DIR} am ${QIMSDK_ONNXRUNTIME_QNN_PATCHES_DIR}/0*.patch; \
    }

# Clone onnx and onnxruntime on the release branches onnxruntime-qnn pins for
#  them in cmake/deps.txt.
ENV QIMSDK_ONNX_SRC_DIR=${QIMSDK_DOWNLOAD_DIR}/onnx
ENV QIMSDK_ONNXRUNTIME_SRC_DIR=${QIMSDK_DOWNLOAD_DIR}/onnxruntime
RUN [ "${QIMSDK_ONNXRUNTIME_COMPILATION}" = "OFF" ]                                           || { \
        QIMSDK_ONNX_DEPS_FILE=${QIMSDK_ONNXRUNTIME_QNN_SRC_DIR}/cmake/deps.txt                  && \
        QIMSDK_ONNX_SRC_BRANCH=$(grep "onnx;" ${QIMSDK_ONNX_DEPS_FILE}                             \
            | rev | cut -d '/' -f 1 | rev | sed -E 's#.*v([0-9.]+)\.zip;.*#rel-\1#')            && \
        QIMSDK_ONNXRUNTIME_SRC_BRANCH=$(grep "ort_core;" ${QIMSDK_ONNX_DEPS_FILE}                  \
            | rev | cut -d '/' -f 1 | rev | sed -E 's#.*v([0-9.]+)\.zip;.*#rel-\1#')            && \
        mkdir -p ${QIMSDK_ONNX_SRC_DIR}                                                         && \
        git -C ${QIMSDK_ONNX_SRC_DIR} init                                                      && \
        git -C ${QIMSDK_ONNX_SRC_DIR}                                                              \
                remote add origin https://github.com/onnx/onnx.git                              && \
        git -C ${QIMSDK_ONNX_SRC_DIR} fetch --depth 1 --no-tags origin ${QIMSDK_ONNX_SRC_BRANCH} && \
        git -C ${QIMSDK_ONNX_SRC_DIR} checkout FETCH_HEAD                                       && \
        mkdir -p ${QIMSDK_ONNXRUNTIME_SRC_DIR}                                                  && \
        git -C ${QIMSDK_ONNXRUNTIME_SRC_DIR} init                                               && \
        git -C ${QIMSDK_ONNXRUNTIME_SRC_DIR}                                                       \
                remote add origin https://github.com/microsoft/onnxruntime                      && \
        git -C ${QIMSDK_ONNXRUNTIME_SRC_DIR} fetch --depth 1 --no-tags origin                      \
                ${QIMSDK_ONNXRUNTIME_SRC_BRANCH}                                                && \
        git -C ${QIMSDK_ONNXRUNTIME_SRC_DIR} checkout FETCH_HEAD                                && \
        git -C ${QIMSDK_ONNXRUNTIME_SRC_DIR} submodule update --init --recursive --depth 1;        \
    }

# Clone flatbuffers. Use the exact git tag as specified in tflite dependency
ENV QIMSDK_FLATBUFFERS_23_5_26_SRC_DIR=${QIMSDK_DOWNLOAD_DIR}/flatbuffers_23.5.26
ENV QIMSDK_FLATBUFFERS_23_5_26_INSTALL_DIR=${QIMSDK_HOST_TOOLS_DIR}/flatbuffers_23.5.26/usr
RUN QIMSDK_FLATBUFFERS_23_5_26_TAG=$(cat ${QIMSDK_TF_SRC_DIR}/tensorflow/lite/tools/cmake/modules/flatbuffers.cmake | \
            grep GIT_TAG | rev | cut -d ' ' -f 1 | rev)                                         && \
    mkdir -p ${QIMSDK_FLATBUFFERS_23_5_26_SRC_DIR}                                              && \
    git -C ${QIMSDK_FLATBUFFERS_23_5_26_SRC_DIR} init                                           && \
    git -C ${QIMSDK_FLATBUFFERS_23_5_26_SRC_DIR}                                                   \
            remote add origin https://github.com/google/flatbuffers.git                         && \
    git -C ${QIMSDK_FLATBUFFERS_23_5_26_SRC_DIR}                                                   \
            fetch --depth 1 origin ${QIMSDK_FLATBUFFERS_23_5_26_TAG}                            && \
    git -C ${QIMSDK_FLATBUFFERS_23_5_26_SRC_DIR} checkout FETCH_HEAD

# Clone abseil-cpp. Use the git tag compatible with tflite 2.16, tflite 2.20 and lite rt 2.1.2
ENV QIMSDK_ABSEIL_CPP_DIR=${QIMSDK_DOWNLOAD_DIR}/abseil-cpp
RUN QIMSDK_ABSEIL_CPP_TAG=d38452e1ee03523a208362186fd42248ff2609f6                              && \
    mkdir -p ${QIMSDK_ABSEIL_CPP_DIR}                                                           && \
    git -C ${QIMSDK_ABSEIL_CPP_DIR} init                                                        && \
    git -C ${QIMSDK_ABSEIL_CPP_DIR}                                                                \
            remote add origin https://github.com/abseil/abseil-cpp.git                          && \
    git -C ${QIMSDK_ABSEIL_CPP_DIR} fetch --depth 1 origin ${QIMSDK_ABSEIL_CPP_TAG}             && \
    git -C ${QIMSDK_ABSEIL_CPP_DIR} checkout FETCH_HEAD

# Add CMake redirects
COPY cmake ${QIMSDK_DOWNLOAD_DIR}/cmake

# Copy Gobject Introspect wrappers
COPY --chmod=755 g-ir-scripts/ /usr/bin/

# Install pyconfig without overwriting existing python packages
#   the needed file is aarch64-linux-gnu/python3.13/pyconfig.h which is provided from the
#   python3.13-dev:arm64 apt package. Installing this package leads to deleting necessary packages
#   needed build time. The following RUN command solves the overwriting problem
RUN cd ${QIMSDK_DOWNLOAD_DIR}                                                                   && \
    cd $(ls -d python3.13-* | head -n1)                                                         && \
    mkdir build                                                                                 && \
    cd build                                                                                    && \
    BUILD_ARCH="$(dpkg --print-architecture)"                                                   && \
    TARGET_ARCH=arm64                                                                           && \
    TARGET_TRIPLET=aarch64-linux-gnu                                                            && \
    PREFIX="${QIMSDK_INSTALL_DIR}/usr"                                                          && \
    LIBDIR="${PREFIX}/lib/${TARGET_TRIPLET}"                                                    && \
    [ "${BUILD_ARCH}" = "${TARGET_ARCH}" ]                                                    && { \
        CC=gcc                                                                                  && \
        AR=ar                                                                                   && \
        RANLIB=ranlib                                                                           && \
        CONFIGURE_ARGS="";                                                                         \
    } || {                                                                                         \
        CC=${TARGET_TRIPLET}-gcc                                                                && \
        AR=${TARGET_TRIPLET}-ar                                                                 && \
        RANLIB=${TARGET_TRIPLET}-ranlib                                                         && \
        CONFIGURE_ARGS="--host=${TARGET_TRIPLET} --build=$(gcc -dumpmachine) --with-build-python"; \
    }                                                                                           && \
    CFLAGS='-UMACHINE_NAME_PATH -DMACHINE_NAME_PATH=\"/run/device-model\"'                         \
        CC="${CC}" AR="${AR}" RANLIB="${RANLIB}"                                                   \
        ac_cv_file__dev_ptmx=yes                                                                   \
        ac_cv_file__dev_ptc=no                                                                     \
        ../configure --enable-loadable-sqlite-extensions                                           \
                --with-ssl-default-suites=openssl --without-ensurepip                              \
                --with-system-expat --with-system-libmpdec=no                                      \
                --with-wheel-pkg-dir=/usr/share/python-wheels/                                     \
                --with-computed-gotos --enable-ipv6 --prefix=/usr                                  \
                --libdir=/usr/lib/$DEB_HOST_MULTIARCH --with-dtrace                                \
                ${CONFIGURE_ARGS}                                                               && \
    mkdir -p /usr/include/aarch64-linux-gnu/python3.13/                                         && \
    mv pyconfig.h /usr/include/aarch64-linux-gnu/python3.13/

# Initialize environment variables
ENV QIMSDK_SRC_DIR=${QIMSDK_BASE_DIR}/src
ENV QIMSDK_PATH_TO_GST_META=${QIMSDK_SRC_DIR}/gst-qti-oss-patches

# media: fetch and build camera metadata library
RUN mkdir -p ${QIMSDK_DOWNLOAD_DIR}/media                                                       && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/media init                                                    && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/media                                                            \
            remote add origin https://android.googlesource.com/platform/system/media.git        && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/media fetch --depth 1 origin main                             && \
    git -C ${QIMSDK_DOWNLOAD_DIR}/media checkout FETCH_HEAD                                     && \
    sed -i '\|ANDROID_API|d'                                                                       \
        ${QIMSDK_DOWNLOAD_DIR}/media/private/camera/include/camera_metadata_hidden.h            && \
    sed -i '\|#include <cutils/compiler\.h>|d'                                                     \
        ${QIMSDK_DOWNLOAD_DIR}/media/private/camera/include/camera_metadata_hidden.h            && \
    sed -i '\|#include <cutils/compiler\.h>|d'                                                     \
        ${QIMSDK_DOWNLOAD_DIR}/media/camera/include/system/camera_metadata.h                    && \
    sed -i '\|ANDROID_API|d'                                                                       \
        ${QIMSDK_DOWNLOAD_DIR}/media/camera/include/system/camera_metadata.h                    && \
    sed -i 's|#include <log/log.h>|#include <stddef.h>\n#define android_errorWriteLog(...)\n#define ALOGE(...)|' \
        ${QIMSDK_DOWNLOAD_DIR}/media/camera/src/camera_metadata.c                               && \
    cat > "${QIMSDK_DOWNLOAD_DIR}/media/CMakeLists.txt" <<'EOF'
cmake_minimum_required(VERSION 3.16)

project(camera_metadata)

add_library(camera_metadata SHARED
    camera/src/camera_metadata.c
)

target_include_directories(camera_metadata PRIVATE
    private/camera/include
    camera/include
)

set_target_properties(camera_metadata PROPERTIES
    VERSION 0.1.0
    SOVERSION 0
    OUTPUT_NAME "camera_metadata"
)

install(TARGETS camera_metadata DESTINATION lib)
EOF

# Build qcom-libdmabufheap
RUN cd ${QIMSDK_DOWNLOAD_DIR}                                                                   && \
    cd $(ls -d qcom-libdmabufheap-* | head -n1)                                                 && \
    MAKEFLAGS="-j${QIMSDK_ARG_MAX_JOBS:-$(nproc)}"                                                 \
    DEB_BUILD_OPTIONS="nocheck parallel=${QIMSDK_ARG_MAX_JOBS:-$(nproc)}" dpkg-buildpackage -b -us -uc -aarm64

# Build fastrpc
RUN cd "${QIMSDK_DOWNLOAD_DIR}"                                                                 && \
    mkdir -p fastrpc                                                                            && \
    git -C fastrpc init                                                                         && \
    git -C fastrpc remote add origin https://github.com/quic/fastrpc.git                        && \
    git -C fastrpc fetch --depth 1 origin v1.0.8                                                && \
    git -C fastrpc checkout FETCH_HEAD                                                          && \
    cd fastrpc                                                                                  && \
    autoreconf -is                                                                              && \
    BUILD_ARCH="$(dpkg --print-architecture)"                                                   && \
    TARGET_ARCH=arm64                                                                           && \
    TARGET_TRIPLET=aarch64-linux-gnu                                                            && \
    PREFIX="${QIMSDK_INSTALL_DIR}/usr"                                                          && \
    LIBDIR="${PREFIX}/lib/${TARGET_TRIPLET}"                                                    && \
    [ "${BUILD_ARCH}" = "${TARGET_ARCH}" ]                                                    && { \
        CC=gcc                                                                                  && \
        AR=ar                                                                                   && \
        RANLIB=ranlib                                                                           && \
        CONFIGURE_ARGS="";                                                                         \
    } || {                                                                                         \
        CC=${TARGET_TRIPLET}-gcc                                                                && \
        AR=${TARGET_TRIPLET}-ar                                                                 && \
        RANLIB=${TARGET_TRIPLET}-ranlib                                                         && \
        CONFIGURE_ARGS="--host=${TARGET_TRIPLET}";                                                 \
    }                                                                                           && \
    CFLAGS='-UMACHINE_NAME_PATH -DMACHINE_NAME_PATH=\"/run/device-model\"'                         \
        CC="${CC}" AR="${AR}" RANLIB="${RANLIB}"                                                   \
        ./configure                                                                                \
            ${CONFIGURE_ARGS}                                                                      \
            --prefix="${PREFIX}"                                                                   \
            --libdir="${LIBDIR}"                                                                && \
    make -j"${QIMSDK_ARG_MAX_JOBS:-$(nproc)}"                                                   && \
    cp ./src/.libs/libcdsprpc.so* ${QIMSDK_INSTALL_DIR}/usr/lib/                                && \
    aarch64-linux-gnu-strip ${QIMSDK_INSTALL_DIR}/usr/lib/libcdsprpc.so*

# Add the QLI Debian archive configuration for build-stage package installation.
COPY apt/ /etc/apt/

# Fetch the QLI archive signing key and install QLI archive packages.
# Smartvenc:                    libqimsdk-smartvenc-dev:arm64
# FastCV:                       libfastcvopt-dev:arm64
# gst-plugin-qmmfsrc:           liburm-dev:arm64
RUN mkdir -p /etc/apt/keyrings                                                                  && \
    wget -O /etc/apt/keyrings/qli-archive-keyring.asc                                              \
            https://deb.debusine.qualcomm.com/qualcomm/qli/signing-keys.asc                     && \
    DEBIAN_FRONTEND=noninteractive apt-get update                                               && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends                      \
            libqimsdk-smartvenc-dev:arm64 libfastcvopt-dev:arm64 liburm-dev:arm64               && \
    apt-get clean                                                                               && \
    rm -rf /var/lib/apt/lists* /var/tmp/*

# gst-qti-oss-patches: fetch
ARG QIMSDK_ARG_GST_QTI_OSS_PATCHES_TAG
RUN GST_PLUGINS_BASE_VERSION=$(find ${QIMSDK_DOWNLOAD_DIR}/gst-plugins-base*                       \
            -maxdepth 1 -type d | head -1 | sed 's/.*-//')                                      && \
    mkdir -p ${QIMSDK_SRC_DIR}/gst-qti-oss-patches                                              && \
    git -C ${QIMSDK_SRC_DIR}/gst-qti-oss-patches init                                           && \
    git -C ${QIMSDK_SRC_DIR}/gst-qti-oss-patches                                                   \
            remote add origin https://github.com/qualcomm/gst-qti-oss-patches.git               && \
    git -C ${QIMSDK_SRC_DIR}/gst-qti-oss-patches fetch --depth 1 origin                            \
            ${QIMSDK_ARG_GST_QTI_OSS_PATCHES_TAG:-${GST_PLUGINS_BASE_VERSION}}                  && \
    git -C ${QIMSDK_SRC_DIR}/gst-qti-oss-patches checkout FETCH_HEAD

# qnp-sdk: fetch and copy the needed headers
ARG QIMSDK_ARG_QNP_VERSION
ENV QIMSDK_QNP_VERSION=${QIMSDK_ARG_QNP_VERSION}
RUN [ -z "$QIMSDK_ARG_QNP_VERSION" ]                                                          && { \
        echo "WARN : QIMSDK_ARG_QNP_VERSION is not provided. Skipping QNN installation." >&2;      \
    } || {                                                                                         \
        export QIMSDK_QNP_SDK=v${QIMSDK_ARG_QNP_VERSION}.zip                                    && \
        export QIMSDK_QNN_LIB_PATH=${QIMSDK_DOWNLOAD_DIR}/qairt/${QIMSDK_ARG_QNP_VERSION}/lib/  && \
        wget -t 10 -T 3600 -P ${QIMSDK_DOWNLOAD_DIR}                                               \
        https://softwarecenter.qualcomm.com/api/download/software/sdks/Qualcomm_AI_Runtime_Community/All/${QIMSDK_ARG_QNP_VERSION}/${QIMSDK_QNP_SDK} && \
        cd ${QIMSDK_DOWNLOAD_DIR}                                                               && \
        unzip ${QIMSDK_QNP_SDK}                                                                 && \
        rm -f ${QIMSDK_QNP_SDK}                                                                 && \
        QIMSDK_ARG_QNP_SDK_VERSION=$(ls qairt)                                                  && \
        cp -r ${QIMSDK_DOWNLOAD_DIR}/qairt/${QIMSDK_ARG_QNP_SDK_VERSION}/include/SNPE/*            \
            /usr/include/.                                                                      && \
        cp -r ${QIMSDK_DOWNLOAD_DIR}/qairt/${QIMSDK_ARG_QNP_SDK_VERSION}/include/QNN/*             \
            /usr/include/.                                                                      && \
        [ ! -d "${QIMSDK_DOWNLOAD_DIR}/qairt/${QIMSDK_ARG_QNP_SDK_VERSION}/include/QAIRT" ]     || \
            cp -rf "${QIMSDK_DOWNLOAD_DIR}/qairt/${QIMSDK_ARG_QNP_SDK_VERSION}/include/QAIRT"      \
            "/usr/include/"                                                                     && \
        cp ${QIMSDK_QNN_LIB_PATH}/hexagon-v66/unsigned/* ${QIMSDK_V66_CDSP_DIR}/                && \
        cp ${QIMSDK_QNN_LIB_PATH}/hexagon-v68/unsigned/* ${QIMSDK_V68_CDSP_DIR}/                && \
        cp ${QIMSDK_QNN_LIB_PATH}/hexagon-v73/unsigned/* ${QIMSDK_V73_CDSP_DIR}/                && \
        cp ${QIMSDK_QNN_LIB_PATH}/hexagon-v75/unsigned/* ${QIMSDK_V75_CDSP_DIR}/                && \
        find "${QIMSDK_QNN_LIB_PATH}/aarch64-oe-linux-gcc11.2"                                     \
            -maxdepth 1 -type f                                                                    \
            \(                                                                                     \
                -name 'libQnnGenAiTransformerCpuOpPkg.so' -o                                       \
                -name 'libhta_hexagon_runtime_qnn.so' -o                                           \
                -name 'libhta_hexagon_runtime_snpe.so' -o                                          \
                -name 'libPlatformValidatorShared.so' -o                                           \
                -name 'libQnnChrometraceProfilingReader.so' -o                                     \
                -name 'libQnnCpu.so' -o                                                            \
                -name 'libQnnDspNetRunExtensions.so' -o                                            \
                -name 'libQnnDsp.so' -o                                                            \
                -name 'libQnnGenAiTransformerModel.so' -o                                          \
                -name 'libQnnGenAiTransformer.so' -o                                               \
                -name 'libQnnGpuNetRunExtensions.so' -o                                            \
                -name 'libQnnGpuProfilingReader.so' -o                                             \
                -name 'libQnnGpu.so' -o                                                            \
                -name 'libQnnHtaNetRunExtensions.so' -o                                            \
                -name 'libQnnHta.so' -o                                                            \
                -name 'libQnnHtpNetRunExtensions.so' -o                                            \
                -name 'libQnnHtpOptraceProfilingReader.so' -o                                      \
                -name 'libQnnHtpPrepare.so' -o                                                     \
                -name 'libQnnHtpProfilingReader.so' -o                                             \
                -name 'libQnnHtp.so' -o                                                            \
                -name 'libQnnDspV66Stub.so' -o                                                     \
                -name 'libQnnDspV66CalculatorStub.so' -o                                           \
                -name 'libQnnHtpV68CalculatorStub.so' -o                                           \
                -name 'libQnnHtpV68Stub.so' -o                                                     \
                -name 'libQnnHtpV73CalculatorStub.so' -o                                           \
                -name 'libQnnHtpV73Stub.so' -o                                                     \
                -name 'libQnnHtpV75CalculatorStub.so' -o                                           \
                -name 'libQnnHtpV75Stub.so' -o                                                     \
                -name 'libQnnIr.so' -o                                                             \
                -name 'libQnnJsonProfilingReader.so' -o                                            \
                -name 'libQnnModelDlc.so' -o                                                       \
                -name 'libQnnSaver.so' -o                                                          \
                -name 'libQnnSystem.so' -o                                                         \
                -name 'libQnnTFLiteDelegate.so' -o                                                 \
                -name 'libSnpeHta.so' -o                                                           \
                -name 'libSnpeHtpPrepare.so' -o                                                    \
                -name 'libSnpeDspV66Stub.so' -o                                                    \
                -name 'libSnpeHtpV68CalculatorStub.so' -o                                          \
                -name 'libSnpeHtpV68Stub.so' -o                                                    \
                -name 'libSnpeHtpV73CalculatorStub.so' -o                                          \
                -name 'libSnpeHtpV73Stub.so' -o                                                    \
                -name 'libSnpeHtpV75CalculatorStub.so' -o                                          \
                -name 'libSnpeHtpV75Stub.so' -o                                                    \
                -name 'libSNPE.so' -o                                                              \
                -name 'libQairtSystem.so' -o                                                       \
                -name 'libQairtDspV66Stub.so' -o                                                   \
                -name 'libQairtHtpV68Stub.so' -o                                                   \
                -name 'libQairtHtpV73Stub.so' -o                                                   \
                -name 'libQairtHtpV75Stub.so' -o                                                   \
                -name 'libQairtHtpPrepare.so' -o                                                   \
                -name 'libQairtHtpBackendExtensions.so' -o                                         \
                -name 'libQairtGpuBackendExtensions.so' -o                                         \
                -name 'libQairtGpu.so' -o                                                          \
                -name 'libQairtDsp.so' -o                                                          \
                -name 'libQairtCpuBackendExtensions.so' -o                                         \
                -name 'libQairtCpu.so' -o                                                          \
                -name 'libQairtHtp.so' -o                                                          \
                -name 'libQairtDspBackendExtensions.so'                                            \
            \)                                                                                     \
            -exec cp -t "${QIMSDK_INSTALL_LIB_DIR}/" {} +;                                         \
    }

# camera-service: fetch
ARG QIMSDK_ARG_CAMERA_SERVICE_TAG
RUN mkdir -p ${QIMSDK_SRC_DIR}/camera-service                                                   && \
    git -C ${QIMSDK_SRC_DIR}/camera-service init                                                && \
    git -C ${QIMSDK_SRC_DIR}/camera-service                                                        \
            remote add origin https://github.com/qualcomm/camera-service.git                    && \
    git -C ${QIMSDK_SRC_DIR}/camera-service fetch --depth 1 origin                                 \
            "${QIMSDK_ARG_CAMERA_SERVICE_TAG:-main}"                                            && \
    git -C ${QIMSDK_SRC_DIR}/camera-service checkout FETCH_HEAD

# qimsdk: fetch
ARG QIMSDK_ARG_GST_PLUGINS_TAG
RUN mkdir -p ${QIMSDK_SRC_DIR}/qimsdk                                                           && \
    git -C ${QIMSDK_SRC_DIR}/qimsdk init                                                        && \
    git -C ${QIMSDK_SRC_DIR}/qimsdk                                                                \
            remote add origin https://github.com/qualcomm/qimsdk.git                            && \
    git -C ${QIMSDK_SRC_DIR}/qimsdk fetch --depth 1 origin                                         \
            "${QIMSDK_ARG_GST_PLUGINS_TAG:-main}"                                               && \
    git -C ${QIMSDK_SRC_DIR}/qimsdk checkout FETCH_HEAD

# solutions-microservices: fetch
ARG QIMSDK_ARG_SOLUTIONS_MICROSERVICES_TAG
RUN mkdir -p ${QIMSDK_SRC_DIR}/solutions-microservices                                          && \
    git -C ${QIMSDK_SRC_DIR}/solutions-microservices init                                       && \
    git -C ${QIMSDK_SRC_DIR}/solutions-microservices                                               \
            remote add origin https://git.codelinaro.org/clo/le/solutions-microservices         && \
    git -C ${QIMSDK_SRC_DIR}/solutions-microservices fetch --depth 1 origin                        \
            "${QIMSDK_ARG_SOLUTIONS_MICROSERVICES_TAG:-iot-solutions.lnx.1.0}"                  && \
    git -C ${QIMSDK_SRC_DIR}/solutions-microservices checkout FETCH_HEAD

# Add development image scripts
COPY scripts ${QIMSDK_SCRIPTS}

# Source container helper scripts from bashrc
RUN echo "source ${QIMSDK_SCRIPTS}/env_setup.sh" >> /root/.bashrc

# Change workdir back to base dir from downloads dir
WORKDIR ${QIMSDK_BASE_DIR}

# Copy the Tensorflow Lite's headers and dependent headers to the sysroot
RUN bash /root/.bashrc qimsdk-copy-tf-lite-headers-to-sysroot

# Call wrapper function to apply all patches
RUN bash /root/.bashrc qimsdk-apply-patches

# Call wrapper build function to compile and install gst plugins
RUN bash /root/.bashrc qimsdk-incremental-build

# Build the Python App Builder and Python example wheels from the fetched qimsdk source
RUN bash /root/.bashrc qimsdk-build-python-wheels

# Create directory to save deb packages
RUN mkdir -p ${QIMSDK_DOWNLOAD_DIR}/debs/

# Copy selected packages to install
RUN cp ${QIMSDK_DOWNLOAD_DIR}/*base-1.0_* ${QIMSDK_DOWNLOAD_DIR}/*alsa_*                           \
       ${QIMSDK_DOWNLOAD_DIR}/*gtk3_* ${QIMSDK_DOWNLOAD_DIR}/*base_*                               \
       ${QIMSDK_DOWNLOAD_DIR}/*base-apps_* ${QIMSDK_DOWNLOAD_DIR}/*good_*                          \
       ${QIMSDK_DOWNLOAD_DIR}/*pulseaudio_* ${QIMSDK_DOWNLOAD_DIR}/*x_*                            \
       ${QIMSDK_DOWNLOAD_DIR}/*base1.0-0_1* ${QIMSDK_DOWNLOAD_DIR}/*bad_*                          \
       ${QIMSDK_DOWNLOAD_DIR}/*bad1.0-0_1*                                                         \
       ${QIMSDK_DOWNLOAD_DIR}/qcom-libdmabufheap_*_arm64.deb                                       \
       ${QIMSDK_DOWNLOAD_DIR}/debs/

# --------------------------------------------------------------------------------------------------

# QIMSDK Device Image
FROM --platform=linux/arm64 debian:trixie-slim AS qimsdk_deploy_arm64

# Set base directory
ENV QIMSDK_BASE_DIR=/mnt/work
ENV QIMSDK_INSTALL_DIR=${QIMSDK_BASE_DIR}/deploy
ENV QIMSDK_DEB_DIR=${QIMSDK_BASE_DIR}/downloads/debs

# Enable Backports repo, grab mesa from there
RUN {                                                                                              \
        echo 'Types: deb deb-src';                                                                 \
        echo 'URIs: http://deb.debian.org/debian';                                                 \
        echo 'Suites: trixie-backports';                                                           \
        echo 'Components: main';                                                                   \
        echo 'Enabled: yes';                                                                       \
        echo 'Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg';                          \
    } > /etc/apt/sources.list.d/trixie-backports.sources                                        && \
    {                                                                                              \
        echo '# for binary packages built from these source packages, score the version from';     \
        echo '# Debian backports higher as to get hardware enabled or better hardware support';    \
        echo '';                                                                                   \
        echo 'Package: src:mesa:any';                                                              \
        echo 'Pin: release n=trixie-backports';                                                    \
        echo 'Pin-Priority: 900';                                                                  \
    } > /etc/apt/preferences.d/debian-backports.pref

# Copy deb packages to device image
COPY --from=qimsdk_build /mnt/work/downloads/debs ${QIMSDK_DEB_DIR}

# Installing dependencies, needed in order for gst plugins to load succesfully runtime:
#  gstreamer base plugins:        gstreamer1.0-tools,
#                                 gstreamer1.0-plugins-base,
#                                 gir1.2-gst-1.0
#                                 libxv1
#                                 gobject-introspection
#                                 flex
#                                 bison
#                                 libglib2.0-0
#  gst-plugin-redissink:          libhiredis1.1.0
#  gst-plugin-restrictedzonedbg:  libopencv-imgproc410
#  gst-plugin-rtspbin:            libgstrtspserver-1.0-0
#  gst-plugin-msgbroker:          librdkafka1
#  qtdemux:                       gstreamer1.0-plugins-good
#  software encoder needed for
#    rtspsrc usecases:            gstreamer1.0-plugins-ugly
#  pulseaudio runtime dependency: pulseaudio
#  fast rpc runtime dependency:   libyaml-0-2:arm64
#  App Builder SDK (cpp)
#    runtime dependency:          libyaml-cpp0.8
#  WebRTC runtime dependency:     gstreamer1.0-nice
#  Mesa Vulkan drivers:           mesa-vulkan-drivers
#  gst-plugin-mlonnx (qtimlonnx) and
#    gst-plugin-camsrc (qticamsrc)
#    runtime dependency:          libprotobuf32t64
#    NOTE: the build stage only installs libprotobuf-dev:arm64, which satisfies compilation but
#    leaves the deploy image without the protobuf runtime, so both plugins fail to load with
#    "libprotobuf.so.32: cannot open shared object file". The soname is version tied, so this
#    package name has to be revisited whenever the Debian protobuf major version changes.
RUN apt-get update                                                                              && \
    DEBIAN_FRONTEND=noninteractive TZ=Etc/UTC apt-get install -y --no-install-recommends           \
            adduser gosu bash-completion nano libhiredis1.1.0 ${QIMSDK_DEB_DIR}/*.deb              \
            gstreamer1.0-tools libgstrtspserver-1.0-0 libopencv-imgproc410 libxv1                  \
            gstreamer1.0-nice libpulse0 librdkafka1 gstreamer1.0-plugins-ugly gir1.2-gst-1.0       \
            libyaml-0-2 mesa-vulkan-drivers libyaml-cpp0.8 libprotobuf32t64                     && \
    apt -y upgrade                                                                              && \
    apt-get autoremove -y                                                                       && \
    apt-get clean                                                                               && \
    rm -rf /var/lib/apt/lists* /var/tmp/*                                                       && \
    rm -rf ${QIMSDK_DEB_DIR}

# Add QTI PPA and install QTI dependencies
#  gpg curl:                        install PPA
#  qcom-adreno1:                    adreno

RUN DEBIAN_FRONTEND=noninteractive apt-get update                                               && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends gpg curl             \
            ca-certificates                                                                     && \
    update-ca-certificates                                                                      && \
    install -d -m 0700 /var/lib/apt/gnupg                                                       && \
    install -d -m 0755 /etc/apt/keyrings                                                        && \
    curl -fsSL "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x33EF0ACBC6FE252590ABBAF21C70EB0C444248D7" | \
            env GNUPGHOME=/var/lib/apt/gnupg gpg --dearmor                                         \
            -o /etc/apt/keyrings/qcom-ppa.gpg                                                   && \
    echo "deb [signed-by=/etc/apt/keyrings/qcom-ppa.gpg] https://ppa.launchpadcontent.net/ubuntu-qcom-iot/qcom-ppa/ubuntu noble main" \
            > /etc/apt/sources.list.d/qcom-ppa.list                                             && \
    apt update                                                                                  && \
    DEBIAN_FRONTEND=noninteractive apt install -y --no-install-recommends                          \
            qcom-adreno1                                                                        && \
    apt-get autoremove -y                                                                       && \
    apt-get clean                                                                               && \
    rm -rf /var/lib/apt/lists* /var/tmp/*                                                       && \
    rm -f /etc/profile.d/qcom-adreno-profile.sh /usr/lib/qcom-adreno-vars.sh

# Add the QLI Debian archive configuration for deploy-stage package installation.
COPY apt/ /etc/apt/

# Reuse the QLI archive signing key fetched in the build stage and install QLI archive runtime
#   packages.
# Smartvenc: libqimsdk-smartvenc1
# FastCV:    libfastcvopt1, qcom-fastcv-binaries
COPY --from=qimsdk_build /etc/apt/keyrings/qli-archive-keyring.asc                                 \
            /etc/apt/keyrings/qli-archive-keyring.asc
RUN DEBIAN_FRONTEND=noninteractive apt-get update                                               && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends                      \
            libqimsdk-smartvenc1 libfastcvopt1 qcom-fastcv-binaries                                \
            userspace-resource-manager userspace-resource-manager-extensions                    && \
    apt-get autoremove -y                                                                       && \
    apt-get clean                                                                               && \
    rm -rf /var/lib/apt/lists* /var/tmp/*

# Create yaml file specifying directories of dsp skel binaries needed for fastrpc
RUN mkdir -p /usr/share/qcom/conf.d                                                             && \
    {                                                                                              \
        echo '# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.';               \
        echo '# SPDX-License-Identifier: MIT';                                                     \
        echo 'machines:';                                                                          \
        echo '  Qualcomm Technologies, Inc. SDM845 HDK:';                                          \
        echo '    DSP_LIBRARY_PATH: v66';                                                          \
        echo '  Qualcomm QCS615 IQ 615 EVK:';                                                      \
        echo '    DSP_LIBRARY_PATH: v66';                                                          \
        echo '  Qualcomm Technologies, Inc. QCS615 Ride (IQ-615 Beta EVK):';                       \
        echo '    DSP_LIBRARY_PATH: v66';                                                          \
        echo '  Qualcomm Technologies, Inc. Shikra IQS EVK:';                                      \
        echo '    DSP_LIBRARY_PATH: v66';                                                          \
        echo '  Qualcomm Technologies, Inc. Shikra CQS EVK:';                                      \
        echo '    DSP_LIBRARY_PATH: v66';                                                          \
        echo '  Qualcomm Technologies, Inc. Shikra CQM EVK:';                                      \
        echo '    DSP_LIBRARY_PATH: v66';                                                          \
        echo '  Qualcomm Technologies, Inc. Robotics RB3gen2:';                                    \
        echo '    DSP_LIBRARY_PATH: v68';                                                          \
        echo '  Qualcomm Technologies, Inc. Robotics RB3gen2 addons vision mezz platform:';        \
        echo '    DSP_LIBRARY_PATH: v68';                                                          \
        echo '  Qualcomm Technologies, Inc. Glymur CRD:';                                          \
        echo '    DSP_LIBRARY_PATH: v68';                                                          \
        echo '  Qualcomm Technologies, Inc. Kaanapali MTP:';                                       \
        echo '    DSP_LIBRARY_PATH: v68';                                                          \
        echo '  Qualcomm Technologies, Inc. QCM6490 IDP:';                                         \
        echo '    DSP_LIBRARY_PATH: v68';                                                          \
        echo '  Thundercomm RUBIK Pi 3:';                                                          \
        echo '    DSP_LIBRARY_PATH: v68';                                                          \
        echo '  Radxa Dragon Q6A:';                                                                \
        echo '    DSP_LIBRARY_PATH: v68';                                                          \
        echo '  Qualcomm Technologies, Inc. Robotics RB5:';                                        \
        echo '    DSP_LIBRARY_PATH: v68';                                                          \
        echo '  Qualcomm Technologies, Inc. Lemans EVK:';                                          \
        echo '    DSP_LIBRARY_PATH: v73';                                                          \
        echo '  Qualcomm Technologies, Inc. Addons IQ 9075 EVK:';                                  \
        echo '    DSP_LIBRARY_PATH: v73';                                                          \
        echo '  Qualcomm Technologies, Inc. Hamoa IoT EVK:';                                       \
        echo '    DSP_LIBRARY_PATH: v73';                                                          \
        echo '  Qualcomm Technologies, Inc. Purwa IoT EVK:';                                       \
        echo '    DSP_LIBRARY_PATH: v73';                                                          \
        echo '  Qualcomm Technologies, Inc. SM8750 MTP:';                                          \
        echo '    DSP_LIBRARY_PATH: v73';                                                          \
        echo '  Qualcomm SA8775P Ride:';                                                           \
        echo '    DSP_LIBRARY_PATH: v73';                                                          \
        echo '  Qualcomm SA8775P Ride Rev3:';                                                      \
        echo '    DSP_LIBRARY_PATH: v73';                                                          \
        echo '  Qualcomm Technologies, Inc. Lemans Ride:';                                         \
        echo '    DSP_LIBRARY_PATH: v73';                                                          \
        echo '  Qualcomm Technologies, Inc. Lemans Ride Rev3:';                                    \
        echo '    DSP_LIBRARY_PATH: v73';                                                          \
        echo '  Arduino VENTUNO Q:';                                                               \
        echo '    DSP_LIBRARY_PATH: v75';                                                          \
        echo '  Qualcomm Technologies, Inc. Monaco EVK:';                                          \
        echo '    DSP_LIBRARY_PATH: v75';                                                          \
        echo '  Qualcomm Technologies, Inc. IQ8 8275 Pro SKU EVK:';                                \
        echo '    DSP_LIBRARY_PATH: v75';                                                          \
        echo '  Qualcomm Technologies, Inc. Monaco Monza addons:';                                 \
        echo '    DSP_LIBRARY_PATH: v75';                                                          \
        echo '  Qualcomm Technologies, Inc. QCS8300 Ride:';                                        \
        echo '    DSP_LIBRARY_PATH: v75';                                                          \
    } > /usr/share/qcom/conf.d/hexagon-dsp-binaries.yaml

# Create USER and add to video group for accessing v4ls devices
RUN addgroup qcom                                                                               && \
    useradd -s /bin/bash -m -g qcom qimsdk                                                      && \
    usermod -aG video qimsdk                                                                    && \
    usermod -aG kmem qimsdk                                                                     && \
    echo qimsdk:asd | chpasswd

# Increase max number of fd to be opened by one process
RUN ulimit -n 16192

# Copy installed binaries to device image
COPY --from=qimsdk_build ${QIMSDK_INSTALL_DIR}/usr /usr

# Copy /etc directory to device image
COPY --from=qimsdk_build ${QIMSDK_INSTALL_DIR}/etc /etc

# Due to permission issues, sample apps are moved to $HOME/.config/qimsdk_samples directory.
# Onwer ship is changed to qimsdk so that user can modify the configuration file in the
# container itself.
ENV XDG_CONFIG_HOME=/home/qimsdk/.config
RUN mkdir -p ${XDG_CONFIG_HOME}/qimsdk_samples                                                  && \
    mv /etc/configs/* ${XDG_CONFIG_HOME}/qimsdk_samples/                                        && \
    chown -R qimsdk:qcom ${XDG_CONFIG_HOME}

# Guard: fail the image build if any bundled GStreamer plugin has unresolved shared libraries.
#   The plugins are cross compiled in the build stage against '-dev' packages, but the deploy
#   stage installs only the runtime ones, so it is easy for a plugin to ship with a dependency
#   that was never installed here. GStreamer degrades silently in that case: gst-plugin-scanner
#   logs a warning and simply omits the element, so the failure only shows up on device as a
#   confusing "no such element" much later. Checking with ldd right after the plugins are copied
#   turns that into an explicit build failure naming the plugin and the missing library.
#   'ldd' comes from libc-bin and is present in debian:trixie-slim, so no extra package is needed.
RUN QIMSDK_PLUGIN_DIR=/usr/lib/aarch64-linux-gnu/gstreamer-1.0                                  && \
    QIMSDK_PLUGIN_BROKEN=0                                                                      && \
    QIMSDK_PLUGIN_CHECKED=0                                                                     && \
    for QIMSDK_PLUGIN in "${QIMSDK_PLUGIN_DIR}"/*.so; do                                           \
        [ -e "${QIMSDK_PLUGIN}" ] || continue;                                                     \
        QIMSDK_PLUGIN_CHECKED=$((QIMSDK_PLUGIN_CHECKED + 1));                                      \
        QIMSDK_PLUGIN_MISSING=$(ldd "${QIMSDK_PLUGIN}" 2>/dev/null | grep "not found" || true);    \
        [ -n "${QIMSDK_PLUGIN_MISSING}" ] || continue;                                             \
        echo "ERROR: $(basename "${QIMSDK_PLUGIN}") has unresolved shared libraries:" >&2;         \
        echo "${QIMSDK_PLUGIN_MISSING}" >&2;                                                       \
        QIMSDK_PLUGIN_BROKEN=$((QIMSDK_PLUGIN_BROKEN + 1));                                        \
    done                                                                                        && \
    echo "Checked ${QIMSDK_PLUGIN_CHECKED} plugin(s), ${QIMSDK_PLUGIN_BROKEN} broken"           && \
    [ "${QIMSDK_PLUGIN_CHECKED}" -gt 0 ]                                                        && \
    [ "${QIMSDK_PLUGIN_BROKEN}" -eq 0 ]

# Change workdir to user home
WORKDIR /home/qimsdk

# Add line to .bashrc to source .bash_aliases file on every shell execution
RUN echo '[ -f ~/.bash_aliases ] && . ~/.bash_aliases\n' >> /root/.bashrc

# Audio, Camera, Display, OpenCL, GStreamer environment variables
ENV XDG_RUNTIME_DIR=/run/user/1000
ENV AUDIO_SOCKET=${XDG_RUNTIME_DIR}/pulse/native
ENV CAMERA_SOCKET=/run/cam_server/le_camera_socket
ENV WAYLAND_DISPLAY=wayland-0
ENV DISPLAY_SOCKET=${XDG_RUNTIME_DIR}/${WAYLAND_DISPLAY}
ENV OCL_ICD_FILENAMES=/usr/lib/aarch64-linux-gnu/libOpenCL_adreno.so.1
ENV GST_DEBUG_NO_COLOR=1
ENV GST_DEBUG=2
ENV GST_PLUGIN_SCANNER=/usr/lib/aarch64-linux-gnu/gstreamer1.0/gstreamer-1.0/gst-plugin-scanner

# Add GPU/Vulkan environment initialization
RUN {                                                                                              \
        echo '#!/bin/sh';                                                                          \
        echo '';                                                                                   \
        echo '# GPU/Vulkan configuration';                                                         \
        echo 'if [ -e /dev/kgsl-3d0 ]; then';                                                      \
        echo '    export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/adrenovk.json';                   \
        echo '    export __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/10_adreno.json'; \
        echo 'else';                                                                               \
        echo '    export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/freedreno_icd.json';              \
        echo '    export __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json'; \
        echo 'fi';                                                                                 \
        echo '';                                                                                   \
    } > /etc/profile.d/qimsdk-gpu.sh                                                            && \
    chmod 644 /etc/profile.d/qimsdk-gpu.sh

# Source qimsdk-gpu for root bash sessions
RUN echo '[ -f /etc/profile.d/qimsdk-gpu.sh ] && . /etc/profile.d/qimsdk-gpu.sh' >> /root/.bashrc

# Source qimsdk-gpu for qimsdk bash sessions
RUN echo '[ -f /etc/profile.d/qimsdk-gpu.sh ] && . /etc/profile.d/qimsdk-gpu.sh' >> /home/qimsdk/.bashrc

# Copy entrypoint files which allow us to drop priveleges after resolving socket ownership
COPY entrypoint.sh /bin/entrypoint.sh
COPY .bash_aliases /root/.bash_aliases

# Create an image where a detached container can run indefinitely
ENTRYPOINT ["/bin/entrypoint.sh"]

CMD ["/bin/bash"]

# QIMSDK Device Image with support for python use-cases
FROM qimsdk_deploy_arm64 AS qimsdk_deploy_py_arm64

# Installing dependencies, needed in order for gst python apps to work runtime:
#  python3, pip and venv:         python3 python3-pip python3-venv
#  gi, gst and cairo bindings:    python3-gi python3-gst-1.0 python3-cairo
# NOTE: only what PyPI cannot serve: gi and cairo are source-only there (the image has no compiler)
#   and gst-1.0 provides the Gst overrides. All other dependencies are fetched from PyPI by pip.
RUN apt-get update                                                                              && \
    DEBIAN_FRONTEND=noninteractive TZ=Etc/UTC apt-get install -y --no-install-recommends           \
            python3 python3-pip python3-venv python3-gi python3-gst-1.0 python3-cairo           && \
    apt -y upgrade                                                                              && \
    apt-get autoremove -y                                                                       && \
    apt-get clean                                                                               && \
    rm -rf /var/lib/apt/lists* /var/tmp/*

# Install into a venv so pip never writes to the apt-managed dist-packages; it needs
#   --system-site-packages as gi, GstQtiML, _gi_gst_qti and the runtime marker live there.
ENV QIMSDK_VENV_DIR=/opt/qimsdk-venv
RUN python3 -m venv --system-site-packages ${QIMSDK_VENV_DIR}
ENV PATH=${QIMSDK_VENV_DIR}/bin:${PATH}

# Install the wheels built by qimsdk_build; they replace the .py files of the CMake options that
#   build.sh turns off (see the NOTEs there).
ENV QIMSDK_WHEELS_DIR=${QIMSDK_BASE_DIR}/wheels
COPY --from=qimsdk_build /mnt/work/wheels ${QIMSDK_WHEELS_DIR}

# Install by path so no same-named PyPI project can win; their dependencies come from PyPI, except
#   gi, cairo and the platform-runtime marker, which the system site-packages already satisfy.
RUN ${QIMSDK_VENV_DIR}/bin/pip install ${QIMSDK_WHEELS_DIR}/*.whl                               && \
    rm -rf ${QIMSDK_WHEELS_DIR}

# Switch user to create the qimsdk user owned runtime directories
USER qimsdk

# QIMSDK_PYTHON_LOGS_PATH needed for proper operation of the reference python app builder scripts
ENV QIMSDK_PYTHON_LOGS_PATH=/home/qimsdk/Downloads
RUN mkdir -p ${QIMSDK_PYTHON_LOGS_PATH}

# Switch user back to root to resume regular operation
USER root

# Create an image where a detached container can run indefinitely
ENTRYPOINT ["/bin/entrypoint.sh"]

CMD ["/bin/bash"]
