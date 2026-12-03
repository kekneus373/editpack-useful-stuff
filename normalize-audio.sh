#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/media.sh"
MEDIA_USAGE="Usage: normalize-audio.sh [shared options] <input> <output>"
media_parse "$@"
((MEDIA_NO_AUDIO)) && media_die "Audio normalization cannot omit audio."
media_paths "${MEDIA_ARGS[@]}"
media_collect

for i in "${!MEDIA_FILES[@]}"; do
    input=${MEDIA_FILES[i]}
    output=$(media_output "$i" -normalized mp3)
    if [[ -e $output && $MEDIA_OVERWRITE == 0 ]]; then
        ((MEDIA_SKIPPED += 1))
        media_log WARN "Skipping existing output: $output"
        continue
    fi
    if ((MEDIA_DRY_RUN)); then
        media_log INFO "DRY RUN: analyze loudness for $input"
        media_log INFO "DRY RUN: normalize and fade audio to $output"
        continue
    fi

    stats=$("$FFMPEG" -hide_banner -nostdin -loglevel info -i "$input" -vn \
        -af 'loudnorm=I=-14:TP=-4:LRA=11:print_format=json' -f null - 2>&1) || {
        ((MEDIA_FAILED += 1))
        media_log ERROR "Loudness analysis failed: $input"
        continue
    }
    while IFS= read -r line || [[ -n $line ]]; do media_log FFMPEG "$line"; done <<< "$stats"

    measured_i=$(sed -nE 's/.*"input_i"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' <<< "$stats" | tail -n 1)
    measured_tp=$(sed -nE 's/.*"input_tp"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' <<< "$stats" | tail -n 1)
    measured_lra=$(sed -nE 's/.*"input_lra"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' <<< "$stats" | tail -n 1)
    measured_thresh=$(sed -nE 's/.*"input_thresh"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' <<< "$stats" | tail -n 1)
    offset=$(sed -nE 's/.*"target_offset"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' <<< "$stats" | tail -n 1)
    if [[ -z $measured_i || -z $measured_tp || -z $measured_lra || -z $measured_thresh || -z $offset ]]; then
        ((MEDIA_FAILED += 1))
        media_log ERROR "Could not read loudness measurements: $input"
        continue
    fi

    duration=$("$FFPROBE" -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$input") || duration=
    if [[ ! $duration =~ ^[0-9]+([.][0-9]+)?$ ]]; then
        ((MEDIA_FAILED += 1))
        media_log ERROR "Could not read media duration: $input"
        continue
    fi
    fade_start=$(awk -v d="$duration" 'BEGIN { printf "%.3f", (d > 5 ? d-5 : 0) }')
    filter="loudnorm=I=-14:TP=-4:LRA=11:measured_I=$measured_i:measured_TP=$measured_tp:measured_LRA=$measured_lra:measured_thresh=$measured_thresh:offset=$offset,afade=t=out:st=$fade_start:d=5"
    if media_run "$output" "$input" -vn -af "$filter" -codec:a libmp3lame -q:a 2; then
        :
    fi
done

media_summary
