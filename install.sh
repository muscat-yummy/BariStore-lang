#!/bin/sh
# One-line installer for the isolated BariStore language test.
# Keep this shell bootstrap short: no heredocs and no nested pipes.
SOURCE='https://raw.githubusercontent.com/muscat-yummy/BariStore-lang/faac4389a02c6b0fca601204f76b5f50486adead/install-baristore-lang.py'
WORK="$HOME/Documents/.baristore-lang-download-$$"

if [ "${TERM_PROGRAM:-}" != "a-Shell" ]; then
  echo 'Run this in a-Shell or a-Shell mini.'
  false
elif ! mkdir -m 700 "$WORK"; then
  echo 'Cannot create the temporary download folder.'
  false
else
  ok=0
  echo 'Downloading the language test build from GitHub...'
  if curl -fSL --connect-timeout 10 --max-time 60 -o "$WORK/install.py" "$SOURCE"; then
    if python3 "$WORK/install.py"; then
      ok=1
    else
      echo 'The test installer failed. See the Python error above.'
    fi
  else
    echo 'The download failed. See the curl error above.'
  fi
  rm -f "$WORK/install.py"
  rmdir "$WORK"
  [ "$ok" = 1 ]
fi
