#!/usr/bin/env bash

FFMPEG=${FFMPEG:-ffmpeg}
FFPROBE=${FFPROBE:-ffprobe}
MEDIA_RECURSIVE=0
MEDIA_NO_AUDIO=0
MEDIA_NO_VIDEO=0
MEDIA_DRY_RUN=0
MEDIA_OVERWRITE=0
MEDIA_LOG=
MEDIA_EXTENSIONS=()
MEDIA_ARGS=()
MEDIA_FILES=()
MEDIA_RELATIVE_FILES=()
MEDIA_INPUT_ROOT=
MEDIA_INPUT_WAS_DIR=0
MEDIA_OUTPUT_PATH=
MEDIA_OUTPUT_IS_DIR=0
MEDIA_FAILED=0
MEDIA_SKIPPED=0
MEDIA_SUCCEEDED=0
MEDIA_USAGE=

media_parse() {
    MEDIA_ARGS=()
    MEDIA_EXTENSIONS=()
    if (($# == 1)) && [[ $1 == -h || $1 == --help ]]; then
        [[ -n $MEDIA_USAGE ]] && printf '%s\n\n' "$MEDIA_USAGE"
        cat <<'EOF'
Shared options:
  -R, --recursive       Process nested folders
  -e, --extension EXT  Filter inputs by extension (repeatable or comma-separated)
  -an, --no-audio       Omit audio streams
  -vn, --no-video       Omit video streams
  --log FILE            Tee the shared log to FILE
  --dry-run             Print FFmpeg commands without running them
  -y, --overwrite       Replace existing outputs
  -n, --no-overwrite    Skip existing outputs (default)
EOF
        exit 0
    fi
    while (($#)); do
        case $1 in
            -R|--recursive) MEDIA_RECURSIVE=1; shift ;;
            -an|--no-audio) MEDIA_NO_AUDIO=1; shift ;;
            -vn|--no-video) MEDIA_NO_VIDEO=1; shift ;;
            --dry-run) MEDIA_DRY_RUN=1; shift ;;
            -y|--overwrite) MEDIA_OVERWRITE=1; shift ;;
            -n|--no-overwrite) MEDIA_OVERWRITE=0; shift ;;
            -e|--extension)
                (($# >= 2)) || media_die "Missing value after $1"
                local -a extensions
                IFS=',' read -r -a extensions <<< "$2"
                MEDIA_EXTENSIONS+=("${extensions[@]}")
                shift 2 ;;
            --log)
                (($# >= 2)) || media_die "Missing value after --log"
                MEDIA_LOG=$2
                shift 2 ;;
            --)
                shift
                MEDIA_ARGS+=("$@")
                break ;;
            *)
                MEDIA_ARGS+=("$1")
                shift ;;
        esac
    done
}

media_die() {
    media_log ERROR "$*"
    exit 2
}

media_log() {
    local level=$1
    shift
    local line
    line="$(date '+%Y-%m-%d %H:%M:%S') [$level] $*"
    if [[ -n $MEDIA_LOG ]]; then
        local log_dir=${MEDIA_LOG%/*}
        [[ $log_dir == "$MEDIA_LOG" ]] && log_dir=.
        mkdir -p -- "$log_dir" || { printf '%s\n' "$line" >&2; return 1; }
        printf '%s\n' "$line" | tee -a "$MEDIA_LOG"
    else
        printf '%s\n' "$line"
    fi
}

media_paths() {
    ((${#MEDIA_ARGS[@]} == 2)) || media_die "Usage: $0 [shared options] <input-file|input-dir> <output-file|output-dir>"
    local input=$1 output=$2
    [[ $input == "~/"* ]] && input="$HOME/${input#\~/}"
    [[ $output == "~/"* ]] && output="$HOME/${output#\~/}"
    if [[ -d $input ]]; then
        MEDIA_INPUT_WAS_DIR=1
        MEDIA_INPUT_ROOT=$(cd -- "$input" && pwd -P) || media_die "Cannot access input directory: $input"
    elif [[ -f $input ]]; then
        local parent=${input%/*}
        [[ $parent == "$input" ]] && parent=.
        MEDIA_INPUT_ROOT=$(cd -- "$parent" && pwd -P) || media_die "Cannot access input file: $input"
        input="$MEDIA_INPUT_ROOT/${input##*/}"
    else
        media_die "Input does not exist: $input"
    fi
    MEDIA_ARGS=()
    MEDIA_INPUT=$input
    MEDIA_OUTPUT_PATH=$output
    MEDIA_OUTPUT_IS_DIR=0
    if [[ -d $output || $output == */ || ${output##*/} != *.* ]]; then
        MEDIA_OUTPUT_IS_DIR=1
    fi
}

media_extension_matches() {
    local file=$1 extension wanted
    ((${#MEDIA_EXTENSIONS[@]} == 0)) && return 0
    extension=${file##*.}
    [[ $file == *.* ]] || extension=
    extension=${extension,,}
    for wanted in "${MEDIA_EXTENSIONS[@]}"; do
        wanted=${wanted#.}
        [[ ${wanted,,} == "$extension" ]] && return 0
    done
    return 1
}

media_collect() {
    MEDIA_FILES=()
    MEDIA_RELATIVE_FILES=()
    local file relative
    if ((MEDIA_INPUT_WAS_DIR)); then
        while IFS= read -r -d '' file; do
            relative=${file#"$MEDIA_INPUT_ROOT"/}
            ((MEDIA_RECURSIVE)) || [[ $relative != */* ]] || continue
            media_extension_matches "$file" || continue
            MEDIA_FILES+=("$file")
            MEDIA_RELATIVE_FILES+=("$relative")
        done < <(find "$MEDIA_INPUT_ROOT" -type f -print0)
    else
        media_extension_matches "$MEDIA_INPUT" || media_die "Input does not match the extension filter."
        MEDIA_FILES+=("$MEDIA_INPUT")
        MEDIA_RELATIVE_FILES+=("${MEDIA_INPUT##*/}")
    fi
    ((${#MEDIA_FILES[@]} > 0)) || media_die "No matching input files found."
}

media_output() {
    local index=$1 suffix=${2:-} extension=${3:-}
    local relative=${MEDIA_RELATIVE_FILES[index]} stem
    stem=${relative%.*}
    [[ $relative == "$stem" ]] && stem=$relative
    if ((MEDIA_OUTPUT_IS_DIR || MEDIA_INPUT_WAS_DIR)); then
        local output_root=$MEDIA_OUTPUT_PATH
        output_root=${output_root%/}
        [[ -n $output_root ]] || output_root=/
        if [[ -z $extension ]]; then extension=${relative##*.}; fi
        [[ $relative == *.* ]] || extension=
        if [[ -n $extension ]]; then
            printf '%s/%s%s.%s' "${output_root%/}" "$stem" "$suffix" "$extension"
        else
            printf '%s/%s%s' "${output_root%/}" "$stem" "$suffix"
        fi
    else
        printf '%s' "$MEDIA_OUTPUT_PATH"
    fi
}

media_exec() {
    local printable
    local -a command=("$FFMPEG" -hide_banner -nostdin -loglevel warning)
    if ((MEDIA_OVERWRITE)); then command+=(-y); else command+=(-n); fi
    command+=("$@")
    if ((MEDIA_DRY_RUN)); then
        printf -v printable '%q ' "${command[@]}"
        media_log INFO "DRY RUN: ${printable% }"
        return 0
    fi
    "${command[@]}" 2>&1 | while IFS= read -r line || [[ -n $line ]]; do media_log FFMPEG "$line"; done
    local status=${PIPESTATUS[0]}
    if ((status != 0)); then
        media_log ERROR "FFmpeg exited with status $status"
        return "$status"
    fi
}

media_run() {
    local input=$2
    local output=$1
    shift
    shift
    if [[ -e $output && $input -ef $output ]]; then
        ((MEDIA_FAILED += 1))
        media_log ERROR "Input and output are the same file: $input"
        return 1
    fi
    if [[ -e $output ]] && (( ! MEDIA_OVERWRITE )); then
        ((MEDIA_SKIPPED += 1))
        media_log WARN "Skipping existing output: $output"
        return 0
    fi
    media_log INFO "Processing: $input -> $output"
    local parent=${output%/*}
    [[ $parent == "$output" ]] && parent=.
    if ((MEDIA_DRY_RUN == 0)) && ! mkdir -p -- "$parent"; then
        ((MEDIA_FAILED += 1))
        media_log ERROR "Cannot create output directory: $parent"
        return 1
    fi
    if media_exec -i "$input" "$@" "$output"; then
        if ((MEDIA_DRY_RUN)); then
            :
        else
            ((MEDIA_SUCCEEDED += 1))
            media_log INFO "Finished: $input"
        fi
        return 0
    fi
    ((MEDIA_FAILED += 1))
    media_log ERROR "Failed: $input"
    return 1
}

media_summary() {
    media_log INFO "Summary: $MEDIA_SUCCEEDED succeeded, $MEDIA_SKIPPED skipped, $MEDIA_FAILED failed"
    ((MEDIA_FAILED == 0))
}
