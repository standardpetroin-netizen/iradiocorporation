#!/usr/bin/env python3
"""Prepare the generated native projects for a CI release build.

`flutter create .` writes android/ and ios/ folders. Two things still need
fixing before a release build works:

  * Android release builds need the INTERNET permission (the template only puts
    it in the debug/profile manifests).
  * The Android lint task of some plugins (webview_flutter_android) crashes on
    newer AGP/JDK combinations, so release lint is turned off.

Run from the flutter_app folder after `flutter create .`:

    python3 tool/ci_patch.py
"""
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent.parent
changed = []

# --- Android: INTERNET permission -------------------------------------------
manifest = root / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
if manifest.exists():
    text = manifest.read_text()
    if "android.permission.INTERNET" not in text:
        text = text.replace(
            "<application",
            '<uses-permission android:name="android.permission.INTERNET"/>\n    <application',
            1,
        )
        manifest.write_text(text)
        changed.append("added INTERNET permission")
else:
    print(f"! {manifest} not found - run `flutter create .` first", file=sys.stderr)
    sys.exit(1)

# --- Android: skip release lint --------------------------------------------
lint_kt = """
    lint {
        checkReleaseBuilds = false
        abortOnError = false
    }
"""
lint_groovy = """
    lintOptions {
        checkReleaseBuilds false
        abortOnError false
    }
"""

for name, snippet in (("build.gradle.kts", lint_kt), ("build.gradle", lint_groovy)):
    gradle = root / "android" / "app" / name
    if not gradle.exists():
        continue
    text = gradle.read_text()
    if "checkReleaseBuilds" in text:
        break
    if "android {" not in text:
        print(f"! no android block in {gradle}", file=sys.stderr)
        break
    text = text.replace("android {", "android {" + snippet, 1)
    gradle.write_text(text)
    changed.append(f"disabled release lint in {name}")
    break

print("[ci_patch] " + (", ".join(changed) if changed else "nothing to change"))
