#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/media.sh"
MEDIA_USAGE="Usage: convert-to-vertical.sh [shared options] [--size WxH] <input> <output>"
media_parse "$@"

width=720
height=1280
tool_args=()
for ((i = 0; i < ${#MEDIA_ARGS[@]}; i++)); do
    case ${MEDIA_ARGS[i]} in
        --size)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --size"
            size=${MEDIA_ARGS[++i]}
            [[ $size =~ ^([0-9]+)x([0-9]+)$ ]] || media_die "Size must look like 720x1280."
            width=${BASH_REMATCH[1]}
            height=${BASH_REMATCH[2]} ;;
        *) tool_args+=("${MEDIA_ARGS[i]}") ;;
    esac
done
MEDIA_ARGS=("${tool_args[@]}")
((MEDIA_NO_VIDEO)) && media_die "Vertical conversion requires a video stream."
media_paths "${MEDIA_ARGS[@]}"
media_collect

filter="scale=$width:$height:force_original_aspect_ratio=decrease,pad=$width:$height:(ow-iw)/2:(oh-ih)/2"
for i in "${!MEDIA_FILES[@]}"; do
    input=${MEDIA_FILES[i]}
    output=$(media_output "$i" -vertical mp4)
    args=(-c:v libx264 -vf "$filter" -preset faster -crf 23)
    if ((MEDIA_NO_AUDIO)); then args+=(-an); else args+=(-c:a aac); fi
    media_run "$output" "$input" "${args[@]}" || true
done

media_summary
