#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/media.sh"
MEDIA_USAGE="Usage: convert-audio.sh [shared options] [--codec CODEC] [--bitrate RATE] [--sample-rate HZ] <input> <output>"
media_parse "$@"

codec=aac
bitrate=128k
sample_rate=44100
tool_args=()
for ((i = 0; i < ${#MEDIA_ARGS[@]}; i++)); do
    case ${MEDIA_ARGS[i]} in
        --codec)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --codec"
            codec=${MEDIA_ARGS[++i]} ;;
        --bitrate)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --bitrate"
            bitrate=${MEDIA_ARGS[++i]} ;;
        --sample-rate)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --sample-rate"
            sample_rate=${MEDIA_ARGS[++i]} ;;
        *) tool_args+=("${MEDIA_ARGS[i]}") ;;
    esac
done
MEDIA_ARGS=("${tool_args[@]}")
media_paths "${MEDIA_ARGS[@]}"
media_collect
((MEDIA_NO_AUDIO)) && media_die "Audio conversion cannot omit its audio stream."

case $codec in
    aac) codec=aac; extension=m4a ;;
    mp3) codec=libmp3lame; extension=mp3 ;;
    pcm_s16le) extension=wav ;;
    libvorbis) extension=ogg ;;
    *) media_die "Codec must be aac, mp3, pcm_s16le, or libvorbis." ;;
esac

for i in "${!MEDIA_FILES[@]}"; do
    input=${MEDIA_FILES[i]}
    output=$(media_output "$i" -converted "$extension")
    media_run "$output" "$input" -vn -c:a "$codec" -b:a "$bitrate" -ar "$sample_rate" || true
done

media_summary
