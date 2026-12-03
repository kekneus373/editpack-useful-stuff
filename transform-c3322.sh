#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/media.sh"
MEDIA_USAGE="Usage: transform-c3322.sh [shared options] <input> <output>"
media_parse "$@"
((MEDIA_NO_VIDEO)) && media_die "C3322 transformation requires a video stream."
media_paths "${MEDIA_ARGS[@]}"
media_collect

for i in "${!MEDIA_FILES[@]}"; do
    input=${MEDIA_FILES[i]}
    output=$(media_output "$i" -r mp4)
    args=(-vf 'transpose=1,scale=144:176' -aspect 3:4 -c:v libx264 -preset veryfast -crf 23)
    if ((MEDIA_NO_AUDIO)); then args+=(-an); else args+=(-c:a aac); fi
    media_run "$output" "$input" "${args[@]}" || true
done

media_summary
