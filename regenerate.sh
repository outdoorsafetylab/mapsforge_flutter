#!/bin/bash
# Regenerates the comparison images. Needs a checkout of upstream master and one of the PR branch,
# OpenAndroMaps' Maldives map and its Elevate theme.
#   ./regenerate.sh <master checkout> <pr checkout> <Maldives_oam.osm.map> <Elevate.xml> <out dir>
set -e
here=$(cd "$(dirname "$0")" && pwd)
for side in master pr; do
  repo=$1; [ $side = pr ] && repo=$2
  dir=$(mktemp -d)
  mkdir "$dir/test" && cp "$here/render_test.dart" "$dir/test/"
  {
    printf 'name: render_evidence\npublish_to: none\nenvironment:\n  sdk: ^3.13.0\ndependencies:\n  flutter:\n    sdk: flutter\n'
    for p in core mapfile renderer rendertheme; do printf '  mapsforge_flutter_%s:\n    path: %s/packages/mapsforge_flutter_%s\n' $p "$repo" $p; done
    printf 'dev_dependencies:\n  flutter_test:\n    sdk: flutter\ndependency_overrides:\n'
    for p in core mapfile renderer rendertheme; do printf '  mapsforge_flutter_%s:\n    path: %s/packages/mapsforge_flutter_%s\n' $p "$repo" $p; done
  } > "$dir/pubspec.yaml"
  (cd "$dir" && flutter pub get >/dev/null && MAP=$3 THEME=$4 OUT=$5 ZOOM=9 NAME=maldives-sw-z9 LABEL=$side MAP_BACKGROUND=1 flutter test test/render_test.dart)
done
