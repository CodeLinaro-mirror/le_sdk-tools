#!/bin/sh

# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause-Clear

# qairt-install.sh: POSIX sh functions for installing the Qualcomm AI Runtime (QAIRT) SDK.
#
# Works under /bin/sh (dash). This file is meant to be SOURCED:
#   . /usr/local/lib/qairt-install.sh
#
# Functions:
#   qairt_install      <QAIRT_VERSION> [PREFIX]  runtime libraries and DSP skels only
#   qairt_install_dev  <QAIRT_VERSION> [PREFIX]  runtime libraries, DSP skels, and headers
#
# PREFIX is optional and defaults to /usr. Installed paths:
#   ${PREFIX}/lib                  QAIRT runtime shared libraries
#   ${PREFIX}/share/hexagon-dsp/hexagon/v<NN>     Hexagon DSP skel dirs (v66, v68, v73, v75)
#   /usr/include                   SNPE/QNN/QAIRT headers (dev only, always fixed path)
#
# Before copying, any QAIRT libraries from a previous install under the same PREFIX are removed.
# The v<NN> DSP skel directories are kept because they may hold other libraries.
#
# The download scratch dir is ${QIMSDK_DOWNLOAD_DIR}/qairt when that variable is set,
# otherwise /tmp/qairt-download.

# Misc runtime libraries. They lack the libQnn*/libQairt*/libSnpe* prefixes, so the glob
# loops do not match them. Each is copied individually if present, since not every SDK
# release ships all of them.
QAIRT_MISC_LIBS="
    libhta_hexagon_runtime_qnn.so
    libhta_hexagon_runtime_snpe.so
    libPlatformValidatorShared.so
"

# _qairt_install_impl: shared implementation behind qairt_install and qairt_install_dev.
# Runs in a subshell so set -e and variables do not leak into the caller's shell.
#
# Arguments:
#   $1  PROG          name used in log and error messages (e.g. qairt-install)
#   $2  WITH_HEADERS  "yes" to install SNPE/QNN/QAIRT headers, "no" to skip them
#   $3  VERSION       QAIRT SDK version to download (required, e.g. 2.47.0.260601)
#   $4  PREFIX        install prefix for libs and DSP skels (e.g. /usr)
#
# Returns 1 on a missing version, non-root user, or missing extracted SDK.
# The extracted SDK is removed for runtime installs to keep the image small. Dev installs
# keep it: scripts/build.sh uses it as onnxruntime_QNN_HOME and for QNN/QAIRT include paths.
_qairt_install_impl() (
    local PROG="${1}"
    local WITH_HEADERS="${2}"
    local VERSION="${3}"
    local PREFIX="${4}"

    set -eu

    if [ -z "${VERSION}" ]; then
        echo "Usage: ${PROG} <QAIRT_VERSION> [PREFIX]" >&2
        return 1
    fi

    local DOWNLOAD_DIR="${QIMSDK_DOWNLOAD_DIR:-/tmp/qairt-download}"
    local LIB_DIR="${PREFIX}/lib"

    # libfastrpc1 from the QLI archive is built with /usr/share/hexagon-dsp as its config base dir and
    # looks up skels in <base>/hexagon/<arch>, the arch being queried from the DSP itself.
    local DSP_ROOT="${PREFIX}/share/hexagon-dsp/hexagon"
    local INCLUDE_DIR="/usr/include"
    local SDK_ZIP="v${VERSION}.zip"
    local SDK_URL="https://softwarecenter.qualcomm.com/api/download/software/sdks/Qualcomm_AI_Runtime_Community/All/${VERSION}/${SDK_ZIP}"
    local SDK_ROOT="${DOWNLOAD_DIR}/qairt"
    local SDK_DIR="${SDK_ROOT}/${VERSION}"
    local AARCH64_LIB_DIR="${SDK_DIR}/lib/aarch64-oe-linux-gcc11.2"

    if [ "$(id -u)" -ne 0 ]; then
        echo "ERROR: ${PROG} must be run as root" >&2
        return 1
    fi

    # Prerequisites: install wget and unzip on demand (non-interactive)
    local MISSING=""
    local TOOL
    for TOOL in wget unzip; do
        if ! command -v "${TOOL}" >/dev/null 2>&1; then
            MISSING="${MISSING} ${TOOL}"
        fi
    done
    if [ -n "${MISSING}" ]; then
        echo "${PROG}: installing missing prerequisites:${MISSING}"
        apt-get update                                                                          && \
        DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends ${MISSING}    || \
        {
            echo "ERROR: failed to install prerequisites:${MISSING}" >&2
            return 1
        }
    fi

    echo "${PROG}: installing QAIRT ${VERSION} into ${PREFIX} (headers: ${WITH_HEADERS})"

    # Download and extract the SDK. Each step must succeed before the next runs.
    mkdir -p "${DOWNLOAD_DIR}"                                                                  && \
    wget -t 10 -T 3600 -P "${DOWNLOAD_DIR}" "${SDK_URL}"                                        && \
    cd "${DOWNLOAD_DIR}"                                                                        && \
    unzip -q -o "${SDK_ZIP}"                                                                    && \
    rm -f "${SDK_ZIP}"                                                                          || \
    {
        echo "ERROR: failed to download or extract ${SDK_URL}" >&2
        return 1
    }

    if [ ! -d "${SDK_DIR}" ]; then
        echo "ERROR: expected SDK directory ${SDK_DIR} not found after extraction" >&2
        return 1
    fi

    # Remove QAIRT libraries from a previous install before copying the new ones.
    # rm -f returns success for unmatched globs, so no existence checks are needed.
    local PATTERN LIB
    echo "${PROG}: removing previous QAIRT libraries from ${PREFIX}"
    for PATTERN in "libQnn*" "libSnpe*" "libSNPE*" "libQairt*"; do
        rm -f "${LIB_DIR}"/${PATTERN}
    done
    for LIB in ${QAIRT_MISC_LIBS}; do
        rm -f "${LIB_DIR}/${LIB}"
    done
    for PATTERN in "libQnn*" "libSnpe*" "libSNPE*" "libQairt*" "libCalculator_skel.so"; do
        rm -f "${DSP_ROOT}"/v*/${PATTERN}
    done

    # Headers are optional: older SDKs may lack QAIRT headers, and future SDKs may drop
    # SNPE and QNN headers.
    if [ "${WITH_HEADERS}" = "yes" ]; then
        mkdir -p "${INCLUDE_DIR}"

        if [ -d "${SDK_DIR}/include/SNPE" ]; then
            cp -rf "${SDK_DIR}/include/SNPE/"* "${INCLUDE_DIR}/"
        fi

        if [ -d "${SDK_DIR}/include/QNN" ]; then
            cp -rf "${SDK_DIR}/include/QNN/"* "${INCLUDE_DIR}/"
        fi

        if [ -d "${SDK_DIR}/include/QAIRT" ]; then
            cp -rf "${SDK_DIR}/include/QAIRT" "${INCLUDE_DIR}/"
        fi
    fi

    # Hexagon DSP skel binaries (runtime and dev)
    local DSP_VERSION
    for DSP_VERSION in 66 68 73 75 81; do
        mkdir -p "${DSP_ROOT}/v${DSP_VERSION}"
        cp "${SDK_DIR}/lib/hexagon-v${DSP_VERSION}/unsigned/"* "${DSP_ROOT}/v${DSP_VERSION}/"
    done

    # Runtime shared libraries (runtime and dev).
    # libSnpe* and libSNPE* are separate globs because sh globbing is case-sensitive.
    # cp fails on an unmatched glob, so each match is checked before copying.
    mkdir -p "${LIB_DIR}"
    for PATTERN in "libQnn*" "libSnpe*" "libSNPE*" "libQairt*"; do
        for LIB in "${AARCH64_LIB_DIR}"/${PATTERN}; do
            [ -f "${LIB}" ] || continue
            cp -f "${LIB}" "${LIB_DIR}/"
        done
    done

    for LIB in ${QAIRT_MISC_LIBS}; do
        if [ -f "${AARCH64_LIB_DIR}/${LIB}" ]; then
            cp -f "${AARCH64_LIB_DIR}/${LIB}" "${LIB_DIR}/"
        else
            echo "WARN: ${LIB} not found in SDK, skipping" >&2
        fi
    done

    if [ "${WITH_HEADERS}" = "no" ]; then
        rm -rf "${SDK_ROOT}"
    fi

    # Rebuild the linker cache. Only directories listed in /etc/ld.so.conf.d/ are indexed,
    # so a custom PREFIX needs an ld.so.conf.d entry before this call to take effect.
    ldconfig

    echo "${PROG}: QAIRT ${VERSION} installed successfully"
    return 0
)

# qairt_install <QAIRT_VERSION> [PREFIX]
#   Arguments:
#     QAIRT_VERSION  required, QAIRT SDK version to install (e.g. 2.47.0.260601)
#     PREFIX         optional, install prefix for runtime libs and DSP skels (default /usr)
#   Installs runtime libraries and DSP skels only (no headers).
qairt_install() {
    _qairt_install_impl "qairt-install" "no" "${1:-}" "${2:-/usr}"
}

# qairt_install_dev <QAIRT_VERSION> [PREFIX]
#   Arguments:
#     QAIRT_VERSION  required, QAIRT SDK version to install (e.g. 2.47.0.260601)
#     PREFIX         optional, install prefix for runtime libs and DSP skels (default /usr)
#   Installs runtime libraries, DSP skels, and SNPE/QNN/QAIRT headers into /usr/include.
qairt_install_dev() {
    _qairt_install_impl "qairt-install-dev" "yes" "${1:-}" "${2:-/usr}"
}
