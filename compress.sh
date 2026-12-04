#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/media.sh"
MEDIA_USAGE="Usage: compress.sh [shared options] [--audio] [--video-bitrate RATE] [--size WxH] [--aspect RATIO] <input> <output>"
media_parse "$@"

audio=0
bitrate=2M
size=1280x720
aspect=16:9
audio_codec=aac
tool_args=()
for ((i = 0; i < ${#MEDIA_ARGS[@]}; i++)); do
    case ${MEDIA_ARGS[i]} in
        --audio) audio=1 ;;
        --video-bitrate)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --video-bitrate"
            bitrate=${MEDIA_ARGS[++i]} ;;
        --size)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --size"
            size=${MEDIA_ARGS[++i]} ;;
        --aspect)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --aspect"
            aspect=${MEDIA_ARGS[++i]} ;;
        --codec)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --codec"
            audio_codec=${MEDIA_ARGS[++i]} ;;
        *) tool_args+=("${MEDIA_ARGS[i]}") ;;
    esac
done
MEDIA_ARGS=("${tool_args[@]}")
((MEDIA_NO_VIDEO)) && audio=1
media_paths "${MEDIA_ARGS[@]}"
media_collect
((audio && MEDIA_NO_AUDIO)) && media_die "The audio-only operation cannot omit audio."

for i in "${!MEDIA_FILES[@]}"; do
    input=${MEDIA_FILES[i]}
    if ((audio)); then
        output=$(media_output "$i" -compressed)
        args=(-c:v copy)
        ((MEDIA_NO_VIDEO)) && args=(-vn)
        if ((MEDIA_NO_AUDIO)); then args+=(-an); else args+=(-c:a "$audio_codec" -b:a 128k -ar 44100); fi
    else
        output=$(media_output "$i" -compressed mp4)
        args=(-c:v libx264 -b:v "$bitrate" -s "$size" -aspect "$aspect" -preset veryfast -r 25)
        if ((MEDIA_NO_AUDIO)); then args+=(-an); else args+=(-c:a "$audio_codec" -b:a 128k -ar 44100); fi
    fi
    media_run "$output" "$input" "${args[@]}" || true
done

media_summary
