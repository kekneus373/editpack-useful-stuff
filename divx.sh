#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/media.sh"
MEDIA_USAGE="Usage: divx.sh [shared options] [--profile pal-widescreen|pal-academy|vertical] [--video-bitrate RATE] <input> <output>"
media_parse "$@"

profile=pal-widescreen
bitrate=2M
tool_args=()
for ((i = 0; i < ${#MEDIA_ARGS[@]}; i++)); do
    case ${MEDIA_ARGS[i]} in
        --profile)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --profile"
            profile=${MEDIA_ARGS[++i]} ;;
        --video-bitrate)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --video-bitrate"
            bitrate=${MEDIA_ARGS[++i]} ;;
        *) tool_args+=("${MEDIA_ARGS[i]}") ;;
    esac
done
MEDIA_ARGS=("${tool_args[@]}")
((MEDIA_NO_VIDEO)) && media_die "DivX encoding requires a video stream."
media_paths "${MEDIA_ARGS[@]}"
media_collect

case $profile in
    pal-widescreen) filter='scale=720:576,setsar=64/45'; aspect=16:9 ;;
    pal-academy) filter='scale=720:576,setsar=16/15'; aspect=4:3 ;;
    vertical) filter='scale=-1:576,pad=720:576:(ow-iw)/2:(oh-ih)/2'; aspect=16:9 ;;
    *) media_die "Profile must be pal-widescreen, pal-academy, or vertical." ;;
esac

for i in "${!MEDIA_FILES[@]}"; do
    input=${MEDIA_FILES[i]}
    output=$(media_output "$i" "" avi)
    args=(-vf "$filter" -c:v libxvid -b:v "$bitrate" -r 25 -aspect "$aspect")
    if ((MEDIA_NO_AUDIO)); then args+=(-an); else args+=(-c:a libmp3lame -b:a 192k); fi
    media_run "$output" "$input" "${args[@]}" || true
done

media_summary
