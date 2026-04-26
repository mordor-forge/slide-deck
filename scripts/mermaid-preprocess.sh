#!/usr/bin/env bash
#
# mermaid-preprocess.sh — Convert ```mermaid fenced blocks to SVG images.
#
# Called by build.sh as the first pipeline step. Decks without mermaid blocks
# pass through untouched (and never require mmdc to be installed).
#
# Usage: mermaid-preprocess.sh <input.md> <output.md>

set -euo pipefail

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
LOCAL_BIN_DIR="$SKILL_ROOT/node_modules/.bin"

# Prefer the repo's local CLI tools so Mermaid preprocessing still works when
# build.sh is invoked from outside the skill directory.
export PATH="$LOCAL_BIN_DIR:$PATH"

# --- arg validation ---
if [[ $# -ne 2 ]]; then
    echo "Usage: mermaid-preprocess.sh <input.md> <output.md>" >&2
    exit 1
fi

input="$1"
output="$2"

if [[ ! -f "$input" ]]; then
    echo "Error: input file not found: $input" >&2
    exit 1
fi

# --- early exit when there are no mermaid blocks ---
if ! grep -q '^ *```mermaid' "$input"; then
    cp "$input" "$output"
    exit 0
fi

# --- check mmdc availability (only reached when mermaid blocks exist) ---
MMDC=""
if command -v mmdc &>/dev/null; then
    MMDC="mmdc"
else
    echo "Error: mmdc (mermaid-cli) is not installed." >&2
    echo "Install repo dependencies first: npm install" >&2
    exit 1
fi

# --- temp directory, cleaned up on exit ---
tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

# --- derive SVG output directory and basename from the output path ---
outdir="$(cd "$(dirname "$output")" && pwd)"
basename="$(basename "$output" .md)"
# strip .processed suffix if present so SVGs get cleaner names
basename="${basename%.processed}"

# --- process line by line ---
block_count=0
in_mermaid=0
mermaid_buf=""

while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ $in_mermaid -eq 0 ]]; then
        # detect opening fence
        if [[ "$line" =~ ^[[:space:]]*\`\`\`mermaid[[:space:]]*$ ]]; then
            in_mermaid=1
            mermaid_buf=""
            continue
        fi
        echo "$line"
    else
        # detect closing fence
        if [[ "$line" =~ ^[[:space:]]*\`\`\`[[:space:]]*$ ]]; then
            in_mermaid=0
            block_count=$((block_count + 1))

            # write mermaid source to temp file
            mmd_file="$tmpdir/block-${block_count}.mmd"
            printf '%s\n' "$mermaid_buf" > "$mmd_file"

            svg_name="${basename}-mermaid-${block_count}.svg"
            svg_path="${outdir}/${svg_name}"

            # render SVG
            #
            # mmdc prints progress/status text to stdout. Because this script is
            # streaming its own stdout into the processed markdown file, we must
            # capture mmdc output separately or it will leak into slide content.
            mmdc_log="$tmpdir/block-${block_count}.log"
            if ! $MMDC -i "$mmd_file" -o "$svg_path" >"$mmdc_log" 2>&1; then
                echo "Error: mmdc failed on mermaid block $block_count" >&2
                sed 's/^/mmdc: /' "$mmdc_log" >&2 || true
                exit 1
            fi

            # emit image reference in place of the fenced block
            echo "![Diagram ${block_count}](${svg_name})"
        else
            # accumulate mermaid content
            if [[ -n "$mermaid_buf" ]]; then
                mermaid_buf="${mermaid_buf}
${line}"
            else
                mermaid_buf="$line"
            fi
        fi
    fi
done < "$input" > "$output"

if [[ $in_mermaid -eq 1 ]]; then
    echo "Error: unterminated mermaid block (opened but never closed with \`\`\`)" >&2
    rm -f "$output"
    exit 1
fi

echo "Preprocessed: ${block_count} mermaid block(s)"
