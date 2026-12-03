#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/media.sh"
MEDIA_USAGE="Usage: list-selected-aspect-ratio-videos.sh [shared options] [--aspect all|widescreen|vertical|academy|square|other] <input> <report-file>"
media_parse "$@"

wanted=all
tool_args=()
for ((i = 0; i < ${#MEDIA_ARGS[@]}; i++)); do
    case ${MEDIA_ARGS[i]} in
        --aspect)
            ((i + 1 < ${#MEDIA_ARGS[@]})) || media_die "Missing value after --aspect"
            wanted=${MEDIA_ARGS[++i]} ;;
        *) tool_args+=("${MEDIA_ARGS[i]}") ;;
    esac
done
MEDIA_ARGS=("${tool_args[@]}")
case $wanted in all|widescreen|vertical|academy|square|other) ;; *) media_die "Unknown aspect category: $wanted" ;; esac
media_paths "${MEDIA_ARGS[@]}"
media_collect

report=$MEDIA_OUTPUT_PATH
if [[ -e $report && $MEDIA_OVERWRITE == 0 ]]; then
    media_log WARN "Skipping existing report: $report"
    exit 0
fi
if ((MEDIA_DRY_RUN)); then
    media_log INFO "DRY RUN: would list '$wanted' videos in $report"
    exit 0
fi
for input in "${MEDIA_FILES[@]}"; do
    [[ -e $report && $input -ef $report ]] && media_die "Report output cannot overwrite an input file."
done
parent=${report%/*}
[[ $parent == "$report" ]] && parent=.
mkdir -p -- "$parent" || media_die "Cannot create report directory: $parent"
printf 'ASPECT\tFILE\n' > "$report" || media_die "Cannot write report: $report"

for input in "${MEDIA_FILES[@]}"; do
    details=$("$FFPROBE" -v error -select_streams v:0 -show_entries stream=width,height,sample_aspect_ratio -of csv=p=0 "$input" 2>/dev/null) || details=
    IFS=, read -r width height sar <<< "$details"
    if [[ ! $width =~ ^[0-9]+$ || ! $height =~ ^[0-9]+$ || $height == 0 ]]; then
        ((MEDIA_SKIPPED += 1))
        media_log WARN "Skipping file without readable video dimensions: $input"
        continue
    fi
    [[ -n $sar && $sar != N/A ]] || sar=1:1
    sar_num=${sar%%:*}
    sar_den=${sar#*:}
    [[ $sar_num =~ ^[0-9]+$ && $sar_den =~ ^[0-9]+$ && $sar_den != 0 ]] || { sar_num=1; sar_den=1; }
    category=$(awk -v w="$width" -v h="$height" -v sn="$sar_num" -v sd="$sar_den" 'BEGIN {
        d=w*sn/(h*sd);
        if (d >= 1.70 && d <= 1.80) print "widescreen";
        else if (d >= 1.29 && d <= 1.38) print "academy";
        else if (d > 0.54 && d < 0.65) print "vertical";
        else if (d > 0.995 && d < 1.005) print "square";
        else print "other";
    }')
    if [[ $wanted == all || $wanted == "$category" ]]; then
        printf '%s\t%s\n' "$category" "$input" >> "$report"
        media_log INFO "$category: $input"
        ((MEDIA_SUCCEEDED += 1))
    else
        ((MEDIA_SKIPPED += 1))
    fi
done

media_log INFO "Report written: $report"
media_summary
