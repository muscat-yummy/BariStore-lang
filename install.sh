#!/bin/sh
# Install the pinned BariStore localization build next to the normal version.
# Run in a-Shell or a-Shell mini. Does not launch the app from the installer.
REV=67c69581be8805a6832adc1e9e5663a6201f5122
SOURCE="https://codeload.github.com/muscat-yummy/BariStore-lang/tar.gz/$REV"
ROOT="$HOME/Documents/BariStore-language-test"
WORK="$ROOT/.install-$$"

if [ "${TERM_PROGRAM:-}" != "a-Shell" ]; then
  printf '%s\n' 'Open a-Shell or a-Shell mini to install this test build.'
elif [ -L "$ROOT" ] || ! mkdir -p "$ROOT" || ! mkdir -m 700 "$WORK"; then
  printf '%s\n' 'Could not create the separate BariStore test folder.'
else
  printf '%s\n' 'Downloading the pinned BariStore language test build...'
  cat > "$WORK/install.py" <<'PY'
import hashlib
import os
from pathlib import Path, PurePosixPath
import sys
import tarfile

REV = "67c69581be8805a6832adc1e9e5663a6201f5122"
DIGEST = "db45f1cd13fde4686df3987cff19af922b98d14e29ca5c9fff249b7ac3149dda"
MARKER = "# BariStore language test launcher"
work = Path(sys.argv[1])
root = work.parent
docs = root.parent
archive = work / "source.tar.gz"
builds = root / "builds"
destination = builds / REV
bin_dir = docs / "bin"
command = bin_dir / "baristore-lang"

try:
    for location in (root, root / "data", builds, destination, bin_dir, command):
        if location.is_symlink():
            raise ValueError("Refusing to follow a symlink: " + location.name)
    if command.exists() and MARKER not in command.read_text(encoding="utf-8").splitlines()[:3]:
        raise ValueError("A different baristore-lang command already exists.")
    with archive.open("rb") as source:
        if hashlib.file_digest(source, "sha256").hexdigest() != DIGEST:
            raise ValueError("Downloaded archive does not match the pinned test build.")
    unpacked = work / "build"
    unpacked.mkdir()
    expected = "BariStore-lang-" + REV
    total = 0
    with tarfile.open(archive, "r:gz") as tar:
        for member in tar:
            parts = PurePosixPath(member.name).parts
            if len(parts) < 2 or parts[:2] != (expected, "baristore"):
                continue
            if ".." in parts or not (member.isdir() or member.isfile()):
                raise ValueError("Unexpected entry in the app package.")
            total += member.size
            if total > 20 * 1024 * 1024:
                raise ValueError("App package is too large.")
            tar.extract(member, unpacked, filter="data")
    package = unpacked / expected
    app = package / "baristore"
    required = ("__init__.py", "launcher.py", "page.html", "lang/en.json",
                "lang/ja.json", "lang/zh-Hans.json", "lang/tr.json")
    if not all((app / path).is_file() for path in required):
        raise ValueError("The test build is missing required files.")
    builds.mkdir(exist_ok=True)
    bin_dir.mkdir(exist_ok=True)
    if destination.exists():
        if not all((destination / "baristore" / path).is_file() for path in required):
            raise ValueError("The existing test build folder is incomplete.")
    else:
        package.rename(destination)
    launcher = work / "baristore-lang"
    launcher.write_text("""#!/usr/bin/env python3
# BariStore language test launcher
import os
from pathlib import Path
import sys

root = Path(__file__).absolute().parent.parent / "BariStore-language-test"
data = root / "data"
if root.is_symlink() or data.is_symlink():
    raise SystemExit("Refusing to use a symlink for test data.")
os.environ["BARISTORE_HOME"] = str(data)
sys.path.insert(0, str(root / "builds" / "%s"))
from baristore import launcher
if sys.argv[1:] not in ([], ["--version"], ["-V"]):
    raise SystemExit("Use baristore-lang or baristore-lang --version.")
raise SystemExit(launcher.run(sys.argv[1:]))
""" % REV, encoding="utf-8")
    launcher.chmod(0o755)
    launcher.replace(command)
except (OSError, ValueError, tarfile.TarError) as error:
    raise SystemExit("Install failed: " + str(error))
PY
  if curl -fsSL -o "$WORK/source.tar.gz" "$SOURCE" && python3 "$WORK/install.py" "$WORK"; then
    printf '%s\n' 'Installed the separate test build. Type baristore-lang to open it.'
  else
    printf '%s\n' 'The test build was not installed. The original BariStore was not changed.'
  fi
  rm -rf "$WORK"
fi
