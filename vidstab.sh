#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/media.sh"
MEDIA_USAGE="Usage: vidstab.sh [shared options] [--video-bitrate RATE] <input> <output>"
media_parse "$@"

bitrate=1500k
tool_args=()
for ((i = 0; i < ${#MEDIA_ARGS[@]}; i++)); do
    case ${MEDIA_ARGS[i]} in
        --video-bitrate)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --video-bitrate"
            bitrate=${MEDIA_ARGS[++i]} ;;
        *) tool_args+=("${MEDIA_ARGS[i]}") ;;
    esac
done
MEDIA_ARGS=("${tool_args[@]}")
((MEDIA_NO_VIDEO)) && media_die "VidStab requires a video stream."
media_paths "${MEDIA_ARGS[@]}"
media_collect

for i in "${!MEDIA_FILES[@]}"; do
    input=${MEDIA_FILES[i]}
    output=$(media_output "$i" -stabilized mp4)
    if [[ -e $output && $output -ef $input ]]; then media_die "Input and output are the same file: $input"; fi
    if [[ -e $output ]] && (( ! MEDIA_OVERWRITE )); then
        ((MEDIA_SKIPPED += 1))
        media_log WARN "Skipping existing output: $output"
        continue
    fi
    parent=${output%/*}
    [[ $parent == "$output" ]] && parent=.
    transform=$parent/.${output##*/}.trf
    if ((MEDIA_DRY_RUN == 0)); then mkdir -p -- "$parent" || media_die "Cannot create output directory: $parent"; fi
    if media_exec -i "$input" -an -vf "vidstabdetect=shakiness=7:result='$transform'" -f null -; then
        args=(-c:v libx264 -b:v "$bitrate" -vf "vidstabtransform=smoothing=30:zoom=5:input='$transform'")
        ((MEDIA_NO_AUDIO)) && args+=(-an)
        if media_run "$output" "$input" "${args[@]}"; then
            ((MEDIA_DRY_RUN)) || rm -f -- "$transform"
        fi
    else
        ((MEDIA_FAILED += 1))
        media_log ERROR "VidStab analysis failed: $input"
        rm -f -- "$transform"
    fi
done

media_summary
