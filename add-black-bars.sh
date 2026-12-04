#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/media.sh"
MEDIA_USAGE="Usage: add-black-bars.sh [shared options] <input> <output>"
media_parse "$@"
((MEDIA_NO_VIDEO)) && media_die "Black-bar conversion requires a video stream."
media_paths "${MEDIA_ARGS[@]}"
media_collect

for i in "${!MEDIA_FILES[@]}"; do
    input=${MEDIA_FILES[i]}
    output=$(media_output "$i" _16-9)
    args=(-vf 'scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2:black')
    if ((MEDIA_NO_AUDIO)); then args+=(-an); else args+=(-c:a aac); fi
    media_run "$output" "$input" "${args[@]}" || true
done

media_summary
