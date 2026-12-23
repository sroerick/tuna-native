#!/bin/bash
set -euo pipefail
while read -r name _; do
  file=${name//\//_}.tpack
  result=$(env -i "$1" verify "$2/$file")
  [[ $result == "ok $name "* ]]
  echo "$file ${result##* }"
done < libraries.manifest
