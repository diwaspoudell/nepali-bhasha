#!/bin/bash
# sheet.sh <name> <columns> <width> <files...>: one contact sheet, printed into the log so it can be read back
N=$1; C=$2; W=$3; shift 3; F=(); for f in "$@"; do [ -f "pictures/$f.jpg" ] && F+=("pictures/$f.jpg"); done; [ ${#F[@]} -gt 0 ] || exit 0
(command -v montage > /dev/null || sudo apt-get install -y imagemagick || brew install imagemagick) > /dev/null 2>&1
montage "${F[@]}" -resize "${W}x" -tile "${C}x" -geometry +6+6 -background '#777' -quality 72 "pictures/sheet-$N.jpg"
echo "SHEET-BEGIN $N"; base64 < "pictures/sheet-$N.jpg" | fold -w 1000 | sed 's/^/B64 /'; echo "SHEET-END $N"
