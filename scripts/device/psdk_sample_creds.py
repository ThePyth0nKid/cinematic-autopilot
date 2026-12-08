#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Runs ON the Manifold. Puts the app data from ~/cinematic/.env.local into the local copy of DJI's
sample header (third-party file on the device only, never in git) so the DJI sample can be built
for the B0-psdk-hello test. Never prints a value; reports only which fields were set.

Usage: python3 ~/cinematic/tools/psdk_sample_creds.py
"""
import re
import sys
from pathlib import Path

HOME = Path.home()
ENV = HOME / "cinematic" / ".env.local"
HEADER = HOME / "cinematic/psdk/samples/sample_c++/platform/linux/manifold3/application/dji_sdk_app_info.h"
FIELDS = {
    "USER_APP_NAME": "PSDK_APP_NAME",
    "USER_APP_ID": "PSDK_APP_ID",
    "USER_APP_KEY": "PSDK_APP_KEY",
    "USER_APP_LICENSE": "PSDK_APP_LICENSE",
    "USER_DEVELOPER_ACCOUNT": "DEVELOPER_ACCOUNT",
}


def read_env(path: Path) -> dict:
    values = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if "=" in line and not line.lstrip().startswith("#"):
            key, _, val = line.partition("=")
            values[key.strip()] = val.strip()
    return values


def c_string(value: str) -> str:
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main() -> int:
    if not ENV.is_file():
        print(f"FEHLER: {ENV} fehlt. Erst set_app_credentials.sh ausführen.", file=sys.stderr)
        return 1
    env = read_env(ENV)
    text = HEADER.read_text(encoding="utf-8")
    done = []
    for define, env_key in FIELDS.items():
        value = env.get(env_key, "")
        if not value:
            print(f"FEHLER: {env_key} fehlt in .env.local", file=sys.stderr)
            return 1
        pattern = re.compile(rf'(#define\s+{define}\s+)"[^"\n]*"')
        text, n = pattern.subn(lambda m: m.group(1) + c_string(value), text, count=1)
        if n != 1:
            print(f"FEHLER: #define {define} nicht im Header gefunden", file=sys.stderr)
            return 1
        done.append(define)
    HEADER.write_text(text, encoding="utf-8")
    HEADER.chmod(0o600)
    print("ok: gesetzt " + ", ".join(done))
    return 0


if __name__ == "__main__":
    sys.exit(main())
