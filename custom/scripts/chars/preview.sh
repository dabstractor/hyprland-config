#!/bin/sh
# fzf preview for charpick: glyph, repeats, tags, codepoint.
ch=$(printf '%s\n' "$1" | cut -f1)
tags=$(printf '%s\n' "$1" | cut -f2)
cp=$(printf '%s\n' "$1" | cut -f3)
printf '\n  %s\n\n  %s\n\n%s\n%s\n' "$ch" "$ch $ch $ch $ch" "$tags" "$cp"
