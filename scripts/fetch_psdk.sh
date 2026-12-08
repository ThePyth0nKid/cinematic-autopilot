#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Fetches the DJI Payload SDK into third_party/psdk and verifies it.
# The PSDK is under DJI's license (LICENSE.txt + EULA.txt in that repo) and must never be committed here.
set -euo pipefail
cd "$(dirname "$0")/.."

PSDK_REPO="https://github.com/dji-sdk/Payload-SDK.git"
PSDK_TAG="3.18.0"
PSDK_COMMIT="f3938d881e1628fc9a12e1b982b77060b9006311"
LIB_SHA256="5725cc72824d915410be59e98cb31b4d269510c4615c1033da8d5fffbffdb5e7"
LIB="third_party/psdk/psdk_lib/lib/aarch64-linux-gnu-gcc/libpayloadsdk.a"

if [[ ! -d third_party/psdk/.git ]]; then
  mkdir -p third_party
  git clone --quiet --depth 1 --branch "$PSDK_TAG" "$PSDK_REPO" third_party/psdk
fi

actual_commit="$(git -C third_party/psdk rev-parse HEAD)"
if [[ "$actual_commit" != "$PSDK_COMMIT" ]]; then
  echo "FAIL: PSDK commit $actual_commit, expected $PSDK_COMMIT (tag $PSDK_TAG)" >&2
  exit 1
fi

actual_sha="$(sha256sum "$LIB" | cut -d' ' -f1)"
if [[ "$actual_sha" != "$LIB_SHA256" ]]; then
  echo "FAIL: sha256 of $LIB is $actual_sha, expected $LIB_SHA256" >&2
  exit 1
fi

echo "OK: PSDK $PSDK_TAG ($PSDK_COMMIT) in third_party/psdk, libpayloadsdk.a verified"
