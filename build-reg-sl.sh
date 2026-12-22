#!/usr/bin/env bash
# EN-01: build Registry or State Land (server and desktop clients) from the ILIS-Development repositories. Needs git and Docker.
# Usage: build-reg-sl.sh reg|sl <new folder>      Result in the new folder: server.ear, lib/ (desktop program files), BUILD-INFO.txt
# To test unpublished changes, set LOCAL_SRC to a folder holding reg/<name> and sl/<name>; nothing is then downloaded from GitHub.
# The web start package (.war) is not made: that step signs the files with FAO's signing key.
# JDK 8, as FAO used. Tests skipped. Starts with an empty library cache. Nothing outside the new folder is changed.
set -euo pipefail
APP=${1:?reg or sl}; DIR=${2:?new folder}; REF=${REF:-master}; MEM=${MEM:-1200m}; LOCAL_SRC=${LOCAL_SRC:-}
[[ $APP = reg || $APP = sl ]] || { echo "first argument must be reg or sl"; exit 1; }
ORG=https://github.com/ILIS-Development
IMAGE=maven@sha256:0f402712b7a469189cfea5ec69cdcadcb32b22aaf1ea62777ab925c3d8470175   # 3.9-eclipse-temurin-8
[ ! -e "$DIR" ] || { echo "$DIR already exists; choose a new folder"; exit 1; }
mkdir -p "$DIR/m2"; DIR=$(cd "$DIR" && pwd)
{ echo "$APP, from ${LOCAL_SRC:-$ORG ($REF)}, $(date -u +%FT%TZ)"; echo "Maven image: $IMAGE"; } > "$DIR/BUILD-INFO.txt"
# repository | folder (the layout the Maven files expect)
while IFS='|' read -r repo path; do
  to="$DIR/src${path:+/$path}"
  if [ -n "$LOCAL_SRC" ]; then mkdir -p "$to"; cp -a "$LOCAL_SRC/$APP/$repo/." "$to/"
  else git clone -q --depth 1 --branch "$REF" "$ORG/$APP-$repo.git" "$to" </dev/null; echo "$APP-$repo $(git -C "$to" rev-parse HEAD)" >> "$DIR/BUILD-INFO.txt"; fi
done <<'L'
code|
common|common/common
rules|common/rules
messaging|common/messaging
help|common/help
services|services
boundary|services/boundary
clients|clients
L
mvn8() { # log name, then Maven arguments
  local log=$1; shift
  docker run --rm --name "build-$APP" -m "$MEM" -u "$(id -u):$(id -g)" -e HOME=/var/maven -e MAVEN_OPTS="-Xmx700m" \
    -v "$DIR/src":/src -v "$DIR/m2":/var/maven/.m2 -w /src "$IMAGE" \
    mvn -B -ntp -Duser.home=/var/maven -Dmaven.test.skip=true "$@" > "$DIR/$log" 2>&1 && return
  echo "$APP $log FAILED"; grep -E '^\[ERROR\]|FAILURE' "$DIR/$log" | cut -c1-500 | sort -u | head -25; return 1
}
S=clients/swing
mvn8 build.log --fail-at-end -pl services/services-ear,$S/desktop,$S/admin,$S/bulk-operations -am clean install
mkdir "$DIR/src/collect"
mvn8 collect.log -pl $S/desktop,$S/admin dependency:copy-dependencies -DincludeScope=runtime -DoutputDirectory=/src/collect
mv "$DIR/src/collect" "$DIR/lib"; cp "$DIR/src/$S/desktop/target/"*.jar "$DIR/src/$S/admin/target/"*.jar "$DIR/lib/"
cp "$DIR"/src/services/services-ear/target/*.ear "$DIR/server.ear"
grep -hE 'Total time|BUILD' "$DIR/build.log"
(cd "$DIR" && sha256sum server.ear lib/*.jar) >> "$DIR/BUILD-INFO.txt"; echo "$APP built: $(ls "$DIR/lib" | wc -l) desktop files"
