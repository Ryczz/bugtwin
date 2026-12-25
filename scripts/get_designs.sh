#!/bin/bash
# Downloads the public chip designs from their own projects into designs/. Nothing in them is changed. Safe to run again.
. "$(dirname "${BASH_SOURCE[0]}")/env.sh"; mkdir -p "$DESIGNS"; cd "$DESIGNS" || exit 1; bad=0
clone(){ # address folder : no working copy is needed, only the history
 for i in 1 2 3 4 5; do [ -d "$2/.git" ] && return; rm -rf "$2.part"; git clone -q --no-checkout "https://github.com/$1" "$2.part" && mv "$2.part" "$2" || sleep 5; done; echo "MISSING $1"; exit 1; }
have(){ git -C "$1" archive "$2" >/dev/null 2>&1; }
need(){ # folder address version : make sure this exact version, and the one before it if ^ is asked for, is here
 local v=${3%%^*}; for i in 1 2 3 4 5; do have "$1" "$3" && return; git -C "$1" fetch -q "https://github.com/$2" "$v" || sleep 5; done; echo "MISSING version $3 of $1"; bad=1; }
echo "downloading (about 500 MB)"
clone lowRISC/ibex ibex; clone openhwgroup/cv32e40p cv32e40p; clone openhwgroup/cva6 cva6; clone Wren6991/Hazard3 Hazard3; clone openhwgroup/cvfpu cvfpu; clone openhwgroup/cv-hpdcache hpdcache
declare -A U=([ibex]=lowRISC/ibex [cvp]=openhwgroup/cv32e40p [cv32e40p]=openhwgroup/cv32e40p [cva6]=openhwgroup/cva6 [h3]=Wren6991/Hazard3)
declare -A F=([ibex]=ibex [cvp]=cv32e40p [cv32e40p]=cv32e40p [cva6]=cva6 [h3]=Hazard3)
L=$( { tail -n +2 "$ROOT/hand-picked/checks.csv" | sed 's/"[^"]*"/x/' | awk -F, '{sub("decoder:","",$3); print $3" "$4}'; tail -qn +2 "$ROOT"/random-fixes/builds_batch*.csv | awk -F, '{print $2" "$3}'; } | sort -u)
while read -r c v; do need "${F[$c]}" "${U[$c]}" "$v"; done <<<"$L"
# the sub-parts that each CVA6 version asks for. The two oldest settings of the first kit do not use the hpdcache part, so a missing one there is not an error
while read -r c v; do [ "$c" = cva6 ] || continue; for p in core/cvfpu:cvfpu:cvfpu core/cache_subsystem/hpdcache:hpdcache:cv-hpdcache; do IFS=: read -r s f u <<<"$p"
 h=$(git -C cva6 ls-tree "$v" "$s" | awk '$2=="commit"{print $3}'); [ -n "$h" ] && need "$f" "openhwgroup/$u" "$h"; done; done <<<"$L"
git -C cvfpu show v0.6.2:src/fpnew_pkg.sv > "$STUBS/pk/fpnew_pkg.sv" || bad=1      # one settings file that old CV32E40P versions ask for
[ $bad = 0 ] && echo "DESIGNS READY" || { echo "NOT READY: run this again"; exit 1; }
