# shared settings
export HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export ROOT="$(cd "$HERE/.." && pwd)"
export DESIGNS="${DESIGNS:-$ROOT/designs}"            # the downloaded public designs
export OFF="${OFF:-$ROOT/official-work}"              # everything downloaded or built for the official tests goes here (about 15 GB)
export OSSCAD="${OSSCAD:-$HOME/oss-cad-suite}"
export PATH="$OFF/tools/bin:$OSSCAD/bin:$PATH"
