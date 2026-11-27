#!/bin/bash
ROOT="$(cd "$(/usr/bin/dirname "$0")" && pwd -P)"
"$ROOT/bin/antigravity-zh.sh" install
result=$?
printf '\n按回车结束。'
read -r _
exit "$result"
