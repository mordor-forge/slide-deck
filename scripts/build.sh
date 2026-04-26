#!/usr/bin/env bash
#
# build.sh — Build orchestrator for slide-deck.
#
# Pipeline: mermaid-preprocess → marp → post-process
#
# Usage:
#   build.sh <deck.md> [--pdf] [--pptx] [--serve]
#
# Flags:
#   --pdf     Also export a PDF
#   --pptx    Also export a PPTX
#   --serve   Start HTTP server on :8080, watch input, rebuild on change

set -euo pipefail

# ---------------------------------------------------------------------------
# Resolve SKILL_ROOT from this script's own location (works when invoked
# from any working directory or via symlink).
# Portable: uses readlink -f on Linux, falls back to a POSIX loop on macOS.
# ---------------------------------------------------------------------------
resolve_path() {
    local target="$1"
    while [ -L "$target" ]; do
        local dir="$(cd "$(dirname "$target")" && pwd)"
        target="$(readlink "$target")"
        [[ "$target" != /* ]] && target="$dir/$target"
    done
    echo "$(cd "$(dirname "$target")" && pwd)/$(basename "$target")"
}
SKILL_ROOT="$(dirname "$(dirname "$(resolve_path "${BASH_SOURCE[0]}")")")"

THEMES_DIR="$SKILL_ROOT/themes"
POST_PROCESS="$SKILL_ROOT/scripts/post-process.mjs"
MERMAID_PREPROCESS="$SKILL_ROOT/scripts/mermaid-preprocess.sh"
LOCAL_BIN_DIR="$SKILL_ROOT/node_modules/.bin"
THEME_BUNDLE_DIR="$(mktemp -d)"
SERVER_PID=""
SERVER_GROUP_PID=""
WATCH_PID=""

# Prefer the repo's locally installed CLI tools so the build works no matter
# where the caller runs it from.
export PATH="$LOCAL_BIN_DIR:$PATH"

kill_process_tree() {
    local pid="$1"
    local child=""

    while IFS= read -r child; do
        [[ -n "$child" ]] || continue
        kill_process_tree "$child"
    done < <(pgrep -P "$pid" 2>/dev/null || true)

    kill -TERM "$pid" 2>/dev/null || true
}

cleanup() {
    if [[ -n "$SERVER_GROUP_PID" ]]; then
        # When available, the HTTP server runs in its own session/process group
        # so we can tear down uv and the child python server together.
        kill -TERM -- "-$SERVER_GROUP_PID" 2>/dev/null || true
    elif [[ -n "$SERVER_PID" ]]; then
        # Fallback when setsid is unavailable: kill the spawned process tree.
        kill_process_tree "$SERVER_PID"
    fi

    if [[ -n "$SERVER_PID" ]]; then
        wait "$SERVER_PID" 2>/dev/null || true
    fi

    if [[ -n "$WATCH_PID" ]]; then
        kill "$WATCH_PID" 2>/dev/null || true
        wait "$WATCH_PID" 2>/dev/null || true
    fi

    SERVER_PID=""
    SERVER_GROUP_PID=""
    WATCH_PID=""
    rm -rf "$THEME_BUNDLE_DIR"
}

terminate() {
    local code="$1"
    cleanup
    trap - EXIT INT TERM
    exit "$code"
}

trap cleanup EXIT
trap 'terminate 130' INT
trap 'terminate 143' TERM

# ---------------------------------------------------------------------------
# Parse arguments
# ---------------------------------------------------------------------------
INPUT=""
FLAG_PDF=0
FLAG_PPTX=0
FLAG_SERVE=0

for arg in "$@"; do
    case "$arg" in
        --pdf)  FLAG_PDF=1 ;;
        --pptx) FLAG_PPTX=1 ;;
        --serve) FLAG_SERVE=1 ;;
        -*)
            echo "Error: unknown flag: $arg" >&2
            echo "Usage: build.sh <deck.md> [--pdf] [--pptx] [--serve]" >&2
            exit 1
            ;;
        *)
            if [[ -z "$INPUT" ]]; then
                INPUT="$arg"
            else
                echo "Error: only one input file expected (got extra: $arg)" >&2
                exit 1
            fi
            ;;
    esac
done

if [[ -z "$INPUT" ]]; then
    echo "Error: no input file specified." >&2
    echo "Usage: build.sh <deck.md> [--pdf] [--pptx] [--serve]" >&2
    exit 1
fi

# Resolve to absolute path so the rest of the script is cwd-independent.
INPUT="$(resolve_path "$INPUT")"

if [[ ! -f "$INPUT" ]]; then
    echo "Error: input file not found: $INPUT" >&2
    exit 1
fi

if ! command -v marp &>/dev/null; then
    echo "Error: marp CLI not found." >&2
    echo "Install repo dependencies first: npm install" >&2
    exit 1
fi

# ---------------------------------------------------------------------------
# Derived paths
# ---------------------------------------------------------------------------
OUTDIR="$(dirname "$INPUT")"
BASENAME="$(basename "$INPUT" .md)"
PROCESSED="${OUTDIR}/${BASENAME}.processed.md"
HTML="${OUTDIR}/${BASENAME}.html"

# ---------------------------------------------------------------------------
# Ensure themes/generated/ exists (theme generator writes here)
# ---------------------------------------------------------------------------
mkdir -p "$THEMES_DIR/generated"

# ---------------------------------------------------------------------------
# Prepare a temporary theme bundle for Marp.
#
# Each shipped/generated theme imports _base.css, but Marp scans every file in a
# --theme-set directory as a candidate theme. That leads to warnings for the
# helper _base.css file, and PDF/PPTX export can also trip over the relative
# local import. We avoid both issues by building a temporary theme set where the
# base CSS is inlined into every concrete theme file.
# ---------------------------------------------------------------------------
prepare_theme_bundle() {
    rm -f "$THEME_BUNDLE_DIR"/*.css

    local src=""
    local dst=""
    for src in "$THEMES_DIR"/*.css "$THEMES_DIR/generated"/*.css; do
        [[ -f "$src" ]] || continue
        [[ "$(basename "$src")" == "_base.css" ]] && continue

        dst="$THEME_BUNDLE_DIR/$(basename "$src")"
        awk -v base="$THEMES_DIR/_base.css" '
            index($0, "@import url(") && index($0, "_base.css") {
                while ((getline line < base) > 0) print line
                close(base)
                next
            }
            { print }
        ' "$src" > "$dst"
    done
}

# ---------------------------------------------------------------------------
# --serve dependency check (only when the flag is set)
# ---------------------------------------------------------------------------
WATCH_CMD=""
if [[ $FLAG_SERVE -eq 1 ]]; then
    if ! command -v uv &>/dev/null; then
        echo "Error: --serve requires uv (for running the HTTP server)." >&2
        echo "Install it: https://docs.astral.sh/uv/getting-started/installation/" >&2
        exit 1
    fi

    if command -v inotifywait &>/dev/null; then
        WATCH_CMD="inotifywait"
    elif command -v fswatch &>/dev/null; then
        WATCH_CMD="fswatch"
    else
        echo "Error: --serve requires a file watcher." >&2
        echo "  Linux: install inotify-tools  (e.g. dnf install inotify-tools)" >&2
        echo "  macOS: install fswatch        (e.g. brew install fswatch)" >&2
        exit 1
    fi
fi

# ---------------------------------------------------------------------------
# do_build()  — run the full pipeline once
# ---------------------------------------------------------------------------
do_build() {
    prepare_theme_bundle

    # 1. Mermaid preprocessing
    bash "$MERMAID_PREPROCESS" "$INPUT" "$PROCESSED"

    # 2. Marp compilation → HTML
    npx marp --no-stdin "$PROCESSED" \
        -o "$HTML" \
        --theme-set "$THEME_BUNDLE_DIR" \
        --html

    # 3. Optional PDF export (--allow-local-files needed for Mermaid SVGs)
    if [[ $FLAG_PDF -eq 1 ]]; then
        npx marp --no-stdin "$PROCESSED" \
            -o "${OUTDIR}/${BASENAME}.pdf" \
            --theme-set "$THEME_BUNDLE_DIR" \
            --html --allow-local-files
    fi

    # 4. Optional PPTX export (--allow-local-files needed for Mermaid SVGs)
    if [[ $FLAG_PPTX -eq 1 ]]; then
        npx marp --no-stdin "$PROCESSED" \
            -o "${OUTDIR}/${BASENAME}.pptx" \
            --theme-set "$THEME_BUNDLE_DIR" \
            --html --allow-local-files
    fi

    # 5. Post-processing (livereload injected only in --serve mode)
    local POST_ARGS=""
    if [[ $FLAG_SERVE -eq 1 ]]; then
        POST_ARGS="--livereload"
    fi
    node "$POST_PROCESS" "$HTML" $POST_ARGS

    # 6. Clean up intermediate file
    rm -f "$PROCESSED"

    echo "Built: $HTML"
}

# ---------------------------------------------------------------------------
# Initial build
# ---------------------------------------------------------------------------
do_build

# ---------------------------------------------------------------------------
# --serve: watch + rebuild loop
# ---------------------------------------------------------------------------
if [[ $FLAG_SERVE -eq 1 ]]; then
    # Start the HTTP server in its own process group when possible so cleanup
    # can reliably terminate both the uv wrapper and the child python server.
    if command -v setsid &>/dev/null; then
        setsid uv run python3 -m http.server 8080 -d "$OUTDIR" &
        SERVER_PID=$!
        SERVER_GROUP_PID="$SERVER_PID"
    else
        uv run python3 -m http.server 8080 -d "$OUTDIR" &
        SERVER_PID=$!
    fi

    echo "Serving on http://localhost:8080/ (watching $INPUT for changes)"

    # Watch loop
    while true; do
        if [[ "$WATCH_CMD" == "inotifywait" ]]; then
            inotifywait -qq -e modify,close_write "$INPUT" &
        else
            # fswatch: emit one event then return (--one-event / -1)
            fswatch -1 "$INPUT" >/dev/null &
        fi
        WATCH_PID=$!
        wait "$WATCH_PID"
        WATCH_PID=""

        do_build
        echo "Rebuilt: $(date +%H:%M:%S)"
    done
fi
