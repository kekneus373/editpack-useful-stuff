#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/media.sh"
MEDIA_USAGE="Usage: pitch.sh [shared options] [--pitch RATIO] [--codec CODEC] [--bitrate RATE] [--sample-rate HZ] <input> <output>"
media_parse "$@"

pitch=0.8
codec=
bitrate=128k
sample_rate=44100
tool_args=()
for ((i = 0; i < ${#MEDIA_ARGS[@]}; i++)); do
    case ${MEDIA_ARGS[i]} in
        --pitch)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --pitch"
            pitch=${MEDIA_ARGS[++i]} ;;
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
((MEDIA_NO_AUDIO && MEDIA_NO_VIDEO)) && media_die "At least one output stream must remain."

if [[ -z $codec ]]; then
    format=${MEDIA_OUTPUT_PATH##*.}
    ((MEDIA_OUTPUT_IS_DIR)) && format=${MEDIA_FILES[0]##*.}
    [[ $format == "$MEDIA_OUTPUT_PATH" ]] && format=${MEDIA_FILES[0]##*.}
    case ${format,,} in
        mp3) codec=libmp3lame ;;
        ogg) codec=libvorbis ;;
        wav) codec=pcm_s16le ;;
        *) codec=aac ;;
    esac
fi
case $codec in
    aac|mp3|ogg|wav)
        case $codec in
            aac) codec=aac ;;
            mp3) codec=libmp3lame ;;
            ogg) codec=libvorbis ;;
            wav) codec=pcm_s16le ;;
        esac ;;
    aac|libmp3lame|libvorbis|pcm_s16le) ;;
    *) media_die "Codec must be aac, mp3, ogg, wav, or an FFmpeg audio encoder." ;;
esac

for i in "${!MEDIA_FILES[@]}"; do
    input=${MEDIA_FILES[i]}
    output=$(media_output "$i" -pitched)
    args=()
    if ((MEDIA_NO_VIDEO)); then args+=(-vn); else args+=(-c:v copy); fi
    if ((MEDIA_NO_AUDIO)); then
        args+=(-an)
    else
        args+=(-af "rubberband=pitch=$pitch" -c:a "$codec" -b:a "$bitrate" -ar "$sample_rate")
    fi
    media_run "$output" "$input" "${args[@]}" || true
done

media_summary
