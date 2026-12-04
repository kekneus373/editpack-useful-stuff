#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/media.sh"
MEDIA_USAGE="Usage: sus.sh [shared options] [--profile nomi|c3322] [--video] <input> <output>"
media_parse "$@"

profile=nomi
video=0
tool_args=()
for ((i = 0; i < ${#MEDIA_ARGS[@]}; i++)); do
    case ${MEDIA_ARGS[i]} in
        --profile)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --profile"
            profile=${MEDIA_ARGS[++i]} ;;
        --video) video=1 ;;
        *) tool_args+=("${MEDIA_ARGS[i]}") ;;
    esac
done
MEDIA_ARGS=("${tool_args[@]}")
((MEDIA_NO_VIDEO)) && video=0
case $profile in nomi|c3322) ;; *) media_die "Profile must be nomi or c3322." ;; esac
media_paths "${MEDIA_ARGS[@]}"
media_collect
((video && MEDIA_NO_VIDEO)) && video=0
((!video && MEDIA_NO_AUDIO)) && media_die "The audio-only profile cannot omit audio."

if [[ $profile == nomi ]]; then
    bitrate=8k
    suffix=-8000
    frame_rate=5
else
    bitrate=16k
    suffix=-16000
    frame_rate=15
fi

for i in "${!MEDIA_FILES[@]}"; do
    input=${MEDIA_FILES[i]}
    if ((video)); then
        output=$(media_output "$i" "$suffix" mp4)
        args=(-c:v libx264 -vf scale=176:144 -preset veryfast -crf 23 -r "$frame_rate")
        if ((MEDIA_NO_AUDIO)); then args+=(-an); else args+=(-ar 16000 -c:a aac -b:a "$bitrate"); fi
    else
        output=$(media_output "$i" "$suffix" mp3)
        args=(-vn -ar 16000 -c:a libmp3lame -b:a "$bitrate")
    fi
    media_run "$output" "$input" "${args[@]}" || true
done

media_summary
