#!/usr/bin/env bash
# bin/bar-look against a scratch style file, a scratch theme, a fake wallpaper
# tool and a fake `omarchy bar` that records what the style file held at each
# switch of the background.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/fake" "$tmp/current/theme" "$tmp/cache"
printf 'foreground = "#eeeeee"\nbackground = "#111111"\n' > "$tmp/current/theme/colors.toml"
touch "$tmp/wall.png"; ln -s "$tmp/wall.png" "$tmp/current/background"
cat > "$tmp/fake/omarchy-bar-text-color" <<EOF2
#!/usr/bin/env bash
echo run >> "$tmp/asked"; cat "$tmp/answer"
EOF2
cat > "$tmp/fake/omarchy" <<EOF2
#!/usr/bin/env bash
case "\$*" in
  "bar position") echo top ;;
  "bar background") cat "$tmp/mode" ;;
  "bar background "*) echo "\$3" > "$tmp/mode"
    # What the bar would show at this switch: is the clearing section in place?
    echo "\$3 \$(grep -c 'background-alpha = 0' "$tmp/shell.toml" 2>/dev/null || true)" >> "$tmp/switches" ;;
esac
EOF2
printf '#!/usr/bin/env bash\nexec omarchy bar "$@"\n' > "$tmp/fake/omarchy-bar"
printf '#!/usr/bin/env bash\necho "[]"\n' > "$tmp/fake/hyprctl"
chmod +x "$tmp/fake/"*
export PATH="$tmp/fake:$PATH" BAR_LOOK_STYLE="$tmp/shell.toml" BAR_LOOK_CURRENT="$tmp/current" XDG_CACHE_HOME="$tmp/cache"
export BAR_LOOK_LEAD=0.01 BAR_LOOK_STAY=0.01 BAR_LOOK_ARRIVED=0.2 BAR_LOOK_AFTER_SOLID=0.01
run="$here/bin/bar-look"
failed=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; failed=1; fi; }
switches() { cat "$tmp/switches" 2>/dev/null | paste -sd, || true; }
reset() { arrived; : > "$tmp/switches"; cp "$tmp/original" "$tmp/shell.toml"; echo "$1" > "$tmp/mode"; }
# Past the moment a clear bar's section is taken out.
arrived() { sleep 0.4; }
inode() { stat -c %i "$tmp/shell.toml"; }

printf '[font]\nbase-size = 11\n\n[bar]\nstatus-slot = 27\n' > "$tmp/original"
echo '#222222' > "$tmp/answer"

reset opaque; before=$(inode); "$run" clear
check "to clear: the switch to Omarchy's clear bar comes after the fade, under the section" '[[ $(switches) == "none 1" ]]'
check "to clear: the section stays until the clear bar has arrived" 'grep -q "background-alpha = 0" "$tmp/shell.toml"'
arrived
check "to clear: then nothing is left in the style file" 'cmp -s "$tmp/shell.toml" "$tmp/original"'
check "the style file was changed in place, never replaced" '[[ $(inode) == "$before" ]]'
"$run" clear; arrived
check "clear again does nothing" '[[ $(switches) == "none 1" ]] && cmp -s "$tmp/shell.toml" "$tmp/original"'
check "the wallpaper was read once" '[[ $(wc -l < "$tmp/asked") == 1 ]]'

reset opaque; "$run" clear; "$run" solid
check "back to solid before the clear bar arrived: the section is already in, and goes at once" '[[ $(switches) == "none 1,opaque 1" ]] && cmp -s "$tmp/shell.toml" "$tmp/original"'
"$run" clear; "$run" solid; "$run" clear; arrived
check "the last look asked for stands" '[[ $(<"$tmp/mode") == none ]] && cmp -s "$tmp/shell.toml" "$tmp/original"'

reset opaque; BAR_LOOK_STAY=5 "$run" clear & sleep 0.2; started=$EPOCHREALTIME; "$run" solid; wait
check "solid asked before the switch to the clear bar: no switch at all, the bar fades back" '[[ -z $(switches) ]] && cmp -s "$tmp/shell.toml" "$tmp/original"'
check "and the waiting clear makes way at once" '(( ${EPOCHREALTIME/[.,]/} - ${started/[.,]/} < 1000000 ))'

printf '[font]\nbase-size = 11' > "$tmp/shell.toml"; echo opaque > "$tmp/mode"; "$run" clear; arrived
check "a style file without a last line end gets one, and nothing else" '[[ $(<"$tmp/shell.toml") == "$(printf "[font]\nbase-size = 11")" ]]'
rm "$tmp/shell.toml"; echo opaque > "$tmp/mode"; "$run" clear; arrived
check "no style file: an empty one is left" '[[ -e $tmp/shell.toml && ! -s $tmp/shell.toml ]]'

reset none; "$run" solid
check "to solid: the switch to the filled bar happens under the section" '[[ $(switches) == "opaque 1" ]]'
check "to solid: the section is gone, so the bar fades in" 'cmp -s "$tmp/shell.toml" "$tmp/original"'
"$run" solid
check "solid again does nothing" '[[ $(switches) == "opaque 1" ]]'

reset none; "$run" solid glassy
check "solid can be glassy" '[[ $(switches) == "glassy 1" ]]'
reset glassy; "$run" clear
check "glassy to clear" '[[ $(switches) == "none 1" ]]'

reset opaque; touch -d tomorrow "$tmp/wall.png"; echo mist > "$tmp/answer"; "$run" clear
check "a busy wallpaper: still clear, Omarchy lays its own mist" '[[ $(switches) == "none 1" ]]'

reset opaque; rm "$tmp/current/background"; "$run" clear; arrived
check "no wallpaper: the bar keeps its fill" '[[ -z $(switches) ]] && cmp -s "$tmp/shell.toml" "$tmp/original"'
ln -s "$tmp/wall.png" "$tmp/current/background"

reset opaque; printf '%s\n\n# bar-clear-when-empty: begin\n[bar]\nbackground-alpha = 0\n# bar-clear-when-empty: end\n' "$(cat "$tmp/original")" > "$tmp/shell.toml"; "$run" solid
check "a section left by an interrupted run is cleaned up" 'cmp -s "$tmp/shell.toml" "$tmp/original"'

reset opaque; "$run" clear; printf '\n[menu]\nborder-width = 1\n' >> "$tmp/shell.toml"; arrived
check "a file edited while the section was in keeps the edit and loses the section" '[[ $(<"$tmp/shell.toml") == "$(cat "$tmp/original"; printf "\n[menu]\nborder-width = 1")" ]]'

check "bad arguments are refused" '! "$run" sideways 2>/dev/null && ! "$run" solid purple 2>/dev/null'
arrived
check "no temporary file is left" '[[ -z $(ls "$tmp" | grep "shell.toml\.") ]]'
exit $failed
