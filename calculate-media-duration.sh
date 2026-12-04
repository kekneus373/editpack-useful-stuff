#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/media.sh"
MEDIA_USAGE="Usage: calculate-media-duration.sh [shared options] <input> <report-file>"
media_parse "$@"
media_paths "${MEDIA_ARGS[@]}"
media_collect

report=$MEDIA_OUTPUT_PATH
if [[ -e $report && $MEDIA_OVERWRITE == 0 ]]; then
    media_log WARN "Skipping existing report: $report"
    exit 0
fi
if ((MEDIA_DRY_RUN)); then
    media_log INFO "DRY RUN: would write duration report to $report"
    exit 0
fi
if [[ -e $report ]]; then
    for input in "${MEDIA_FILES[@]}"; do
        [[ $input -ef $report ]] && media_die "Report output cannot overwrite an input file."
    done
fi
parent=${report%/*}
[[ $parent == "$report" ]] && parent=.
mkdir -p -- "$parent" || media_die "Cannot create report directory: $parent"
printf 'SECONDS\tFILE\tDURATION\n' > "$report" || media_die "Cannot write report: $report"

total=0
for input in "${MEDIA_FILES[@]}"; do
    duration=$("$FFPROBE" -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$input" 2>/dev/null) || duration=
    if [[ $duration =~ ^[0-9]+([.][0-9]+)?$ ]]; then
        line=$(awk -v d="$duration" -v f="$input" 'BEGIN {
            h=int(d/3600); m=int((d-h*3600)/60); s=int(d-h*3600-m*60+0.5);
            printf "%.3f\t%s\t%dh %dm %ds", d,f,h,m,s
        }')
        printf '%s\n' "$line" >> "$report"
        media_log INFO "$input: ${line#*$'\t'}"
        total=$(awk -v a="$total" -v b="$duration" 'BEGIN { printf "%.3f", a+b }')
        ((MEDIA_SUCCEEDED += 1))
    else
        ((MEDIA_SKIPPED += 1))
        media_log WARN "Skipping file with no readable duration: $input"
    fi
done

summary=$(awk -v d="$total" 'BEGIN {
    h=int(d/3600); m=int((d-h*3600)/60); s=int(d-h*3600-m*60+0.5);
    printf "TOTAL\t\t%dh %dm %ds", h,m,s
}')
printf '%s\n' "$summary" >> "$report"
media_log INFO "Report written: $report"
media_summary
