#!/usr/bin/env bash
# Switch Starship prompt style (minimal | pills | rail | end4) and render ~/.cache/rei/starship.toml
# with matugen colors from the current wallpaper (using scheme-tonal-spot when shell is Mono).
set -euo pipefail
style="${1:-minimal}"
case "$style" in
    minimal|pills|rail|end4) ;;
    *) echo "usage: prompt-set.sh minimal|pills|rail|end4" >&2; exit 2 ;;
esac

cache="$HOME/.cache/rei"
mkdir -p "$cache"
printf '%s\n' "$style" > "$cache/prompt-style"

tpl="$HOME/.config/matugen/templates/prompts/$style.toml"
[ -r "$tpl" ] || { echo "prompt-set.sh: missing template $tpl" >&2; exit 1; }

mode="$(cat "$cache/mode" 2>/dev/null || echo dark)"
scheme="$(cat "$cache/scheme" 2>/dev/null || echo scheme-content)"
[ "$scheme" = "scheme-monochrome" ] && scheme="scheme-tonal-spot"
img="$(cat "$cache/current_wallpaper" 2>/dev/null || true)"

tmp_cfg="$(mktemp)"
trap 'rm -f "$tmp_cfg"' EXIT
cat > "$tmp_cfg" <<EOF
[config]
version_check = false

[templates.starship]
input_path = '$tpl'
output_path = '$cache/starship.toml'
EOF

if command -v matugen >/dev/null; then
    if [ -n "$img" ] && [ -r "$img" ]; then
        matugen image "$img" -c "$tmp_cfg" -t "$scheme" -m "$mode" --source-color-index 0 -q
    else
        matugen color hex "#808080" -c "$tmp_cfg" -t scheme-monochrome -m "$mode" -q
    fi
fi
