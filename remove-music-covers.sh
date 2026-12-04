#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/media.sh"
MEDIA_USAGE="Usage: remove-music-covers.sh [shared options] [--format mp3|ogg|m4a|wav] <input> <output>"
media_parse "$@"

format=mp3
tool_args=()
for ((i = 0; i < ${#MEDIA_ARGS[@]}; i++)); do
    case ${MEDIA_ARGS[i]} in
        --format)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --format"
            format=${MEDIA_ARGS[++i]#.} ;;
        *) tool_args+=("${MEDIA_ARGS[i]}") ;;
    esac
done
MEDIA_ARGS=("${tool_args[@]}")
case $format in mp3|ogg|m4a|wav) ;; *) media_die "Format must be mp3, ogg, m4a, or wav." ;; esac
media_paths "${MEDIA_ARGS[@]}"
media_collect

for i in "${!MEDIA_FILES[@]}"; do
    input=${MEDIA_FILES[i]}
    output=$(media_output "$i" "" "$format")
    media_run "$output" "$input" -map 0:a -q:a 1 || true
done

media_summary
