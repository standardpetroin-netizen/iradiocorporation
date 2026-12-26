#!/usr/bin/env python3
"""Sign a Flutter .aab with the real upload key.

`flutter build appbundle --release` signs the bundle with the debug keystore
unless a release signing config exists, and Google Play rejects a bundle
"signed in debug mode". This removes the existing signature files and signs
the bundle again with the upload key, using the JDK's jarsigner.

Run from the repository root, with a JDK on PATH:

    KEYSTORE_PASSWORD=... KEY_ALIAS=... KEY_PASSWORD=... \
        python3 tool/resign_aab.py <bundle.aab> <keystore-file>

Exits 0 without touching the bundle when KEYSTORE_PASSWORD or KEY_ALIAS is
empty, so the workflow still works before the secrets are configured.
"""
import os
import shutil
import subprocess
import sys
import tempfile
import zipfile

SIGNATURE_SUFFIXES = (".SF", ".RSA", ".DSA", ".EC", ".MF")


def strip_signature(src: str, dst: str) -> int:
    """Copy every entry except META-INF signature files; return entry count."""
    zin = zipfile.ZipFile(src)
    zout = zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED)
    kept = 0
    for item in zin.infolist():
        name = item.filename
        if name.startswith("META-INF/") and name.upper().endswith(SIGNATURE_SUFFIXES):
            continue
        entry = zipfile.ZipInfo(name, date_time=item.date_time)
        entry.compress_type = item.compress_type
        entry.external_attr = item.external_attr
        zout.writestr(entry, zin.read(name))
        kept += 1
    zout.close()
    zin.close()
    return kept


def main() -> int:
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    bundle, keystore = sys.argv[1], sys.argv[2]
    alias = os.environ.get("KEY_ALIAS", "")
    storepass = os.environ.get("KEYSTORE_PASSWORD", "")
    keypass = os.environ.get("KEY_PASSWORD", "") or storepass

    if not alias or not storepass:
        print("[resign] KEY_ALIAS / KEYSTORE_PASSWORD not set - bundle left as built.")
        return 0
    if not os.path.exists(bundle):
        print(f"[resign] bundle not found: {bundle}")
        return 1

    work = tempfile.mkdtemp()
    unsigned = os.path.join(work, "unsigned.aab")
    kept = strip_signature(bundle, unsigned)
    print(f"[resign] stripped signature, {kept} entries kept")

    cmd = [
        "jarsigner",
        "-keystore", keystore,
        "-storepass", storepass,
        "-keypass", keypass,
        "-sigalg", "SHA256withRSA",
        "-digestalg", "SHA-256",
        unsigned,
        alias,
    ]
    result = subprocess.run(cmd, capture_output=True, text=True)
    print(result.stdout.strip())
    if result.returncode != 0:
        print(result.stderr.strip())
        return result.returncode

    shutil.move(unsigned, bundle)
    verify = subprocess.run(["jarsigner", "-verify", bundle], capture_output=True, text=True)
    ok = "jar verified" in verify.stdout
    print(f"[resign] {bundle} verified: {ok}")
    if ok:
        with zipfile.ZipFile(bundle) as z:
            certs = [
                z.read(n)
                for n in z.namelist()
                if n.startswith("META-INF/") and n.upper().endswith((".RSA", ".DSA", ".EC"))
            ]
        if not certs or any(b"Android Debug" in c for c in certs):
            print("[resign] bundle is still signed with the debug key")
            ok = False
    shutil.rmtree(work, ignore_errors=True)
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
