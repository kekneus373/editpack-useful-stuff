#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/media.sh"
MEDIA_USAGE="Usage: trim.sh [shared options] --start TIME --duration TIME <input> <output>"
media_parse "$@"

start=
duration=
tool_args=()
for ((i = 0; i < ${#MEDIA_ARGS[@]}; i++)); do
    case ${MEDIA_ARGS[i]} in
        --start)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --start"
            start=${MEDIA_ARGS[++i]} ;;
        --duration)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --duration"
            duration=${MEDIA_ARGS[++i]} ;;
        *) tool_args+=("${MEDIA_ARGS[i]}") ;;
    esac
done
MEDIA_ARGS=("${tool_args[@]}")
((MEDIA_NO_VIDEO)) && media_die "Trimming requires a video stream."
if [[ -t 0 ]]; then
    [[ -n $start ]] || read -r -p "Start time (e.g. 00:00:10): " start
    [[ -n $duration ]] || read -r -p "Duration (e.g. 00:00:20): " duration
fi
[[ -n $start && -n $duration ]] || media_die "Use --start TIME and --duration TIME."
media_paths "${MEDIA_ARGS[@]}"
media_collect

for i in "${!MEDIA_FILES[@]}"; do
    input=${MEDIA_FILES[i]}
    output=$(media_output "$i" -trimmed mp4)
    args=(-ss "$start" -t "$duration" -c:v libx264 -preset faster)
    if ((MEDIA_NO_AUDIO)); then args+=(-an); else args+=(-c:a aac); fi
    media_run "$output" "$input" "${args[@]}" || true
done

media_summary
