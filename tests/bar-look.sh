#!/usr/bin/env bash
# bin/bar-look against a scratch style file, a scratch theme and a fake
# wallpaper tool.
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
printf '#!/usr/bin/env bash\necho top\n' > "$tmp/fake/omarchy"
printf '#!/usr/bin/env bash\necho "[]"\n' > "$tmp/fake/hyprctl"
chmod +x "$tmp/fake/"*
export PATH="$tmp/fake:$PATH" BAR_LOOK_STYLE="$tmp/shell.toml" BAR_LOOK_CURRENT="$tmp/current" XDG_CACHE_HOME="$tmp/cache"
run="$here/bin/bar-look"
failed=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; failed=1; fi; }

printf '[font]\nbase-size = 11\n\n[bar]\nstatus-slot = 27\n' > "$tmp/shell.toml"; cp "$tmp/shell.toml" "$tmp/original"
echo '#222222' > "$tmp/answer"
"$run" clear
check "clear: no fill and the wallpaper's text color" 'grep -qx "background-alpha = 0" "$tmp/shell.toml" && grep -qx "text = \"#222222\"" "$tmp/shell.toml"'
check "the rest of the file is kept" '[[ $(head -5 "$tmp/shell.toml") == "$(cat "$tmp/original")" ]]'
stamp=$(stat -c %y "$tmp/shell.toml"); sleep 0.05; "$run" clear
check "clear again writes nothing" '[[ $(stat -c %y "$tmp/shell.toml") == "$stamp" ]]'
check "the wallpaper was read once" '[[ $(wc -l < "$tmp/asked") == 1 ]]'
sleep 0.05; touch "$tmp/wall.png"; echo mist > "$tmp/answer"; "$run" clear
check "a new, busy wallpaper: a veil of fill and the theme's text" 'grep -qx "background-alpha = 0.6" "$tmp/shell.toml" && ! grep -q "^text" "$tmp/shell.toml"'
"$run" solid
check "solid gives the file back as it was" 'cmp -s "$tmp/shell.toml" "$tmp/original"'
"$run" solid
check "solid again changes nothing" 'cmp -s "$tmp/shell.toml" "$tmp/original"'
rm "$tmp/current/background"; "$run" clear
check "no wallpaper: the bar keeps its fill" 'cmp -s "$tmp/shell.toml" "$tmp/original"'
rm "$tmp/shell.toml"; ln -s "$tmp/wall.png" "$tmp/current/background"; echo '#222222' > "$tmp/answer"; touch "$tmp/wall.png"; "$run" clear
check "no style file yet: one is made" 'grep -qx "background-alpha = 0" "$tmp/shell.toml"'
check "no temporary file is left" '[[ -z $(ls "$tmp" | grep "shell.toml\.") ]]'
exit $failed
