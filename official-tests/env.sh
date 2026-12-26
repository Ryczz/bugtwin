# shared settings
export HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export ROOT="$(cd "$HERE/.." && pwd)"
export DESIGNS="${DESIGNS:-$ROOT/designs}"            # the downloaded public designs
export OFF="${OFF:-$ROOT/official-work}"              # everything downloaded or built for the official tests goes here (about 15 GB)
export OSSCAD="${OSSCAD:-$HOME/oss-cad-suite}"
# The scripts delete and rebuild their own folders, so a space in one of these paths could make them delete the wrong one. Stop before doing anything
for p in "$ROOT" "$DESIGNS" "$OSSCAD" "${OFF:-}"; do case $p in *[[:space:]\*\?\[]*) echo "STOP: this path contains a space or one of * ? [ : $p"; echo "Move the release to a simple folder, for example ~/bugtwin, and run it again."; exit 1;; esac; done
export PATH="$OFF/tools/bin:$OSSCAD/bin:$PATH"
