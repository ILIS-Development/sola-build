#!/usr/bin/env bash
# EN-01: build Registry Web Admin (reg-admin, sola-web-admin 1504a) from the ILIS-Development repositories. Needs git and Docker.
# Usage: build-reg-admin.sh <new folder> [maven settings file]      Result: <new folder>/web-admin.war and BUILD-INFO.txt
# Web Admin needs Community Server 1712a libraries and Registry 1503a libraries, so the script builds both first, from the
# branch release-1712a in the cs-* repositories (FAO's last 1712a commit before it built its copy, 5 Feb 2019, with corrected
# download addresses). CS_REF and REF choose other branches. To test unpublished CS changes, set LOCAL_CS to a folder in the
# cs layout (common/common, services, ...: files only); CS is then copied from there, not downloaded.
# JDK 8, as FAO used. Tests skipped. Starts with an empty library cache. Nothing outside the new folder is changed.
set -euo pipefail
DIR=${1:?new folder}; SETTINGS=${2:-}; REF=${REF:-master}; CS_REF=${CS_REF:-release-1712a}; LOCAL_CS=${LOCAL_CS:-}; MEM=${MEM:-1200m}
ORG=https://github.com/ILIS-Development
IMAGE=maven@sha256:0f402712b7a469189cfea5ec69cdcadcb32b22aaf1ea62777ab925c3d8470175   # 3.9-eclipse-temurin-8
[ ! -e "$DIR" ] || { echo "$DIR already exists; choose a new folder"; exit 1; }
mkdir -p "$DIR/m2"; DIR=$(cd "$DIR" && pwd); [ -z "$SETTINGS" ] || cp "$SETTINGS" "$DIR/m2/settings.xml"
{ echo "reg-admin, from $ORG, $(date -u +%FT%TZ)"; echo "Maven image: $IMAGE"; echo "Settings file: ${SETTINGS:-none}"; } > "$DIR/BUILD-INFO.txt"
# repository | branch | folder
while IFS='|' read -r repo ref path; do
  to="$DIR/src/$path"
  [ "$ref" = CS ] && ref=$CS_REF || ref=$REF
  if [ -n "$LOCAL_CS" ] && [[ $path = cs* ]]; then mkdir -p "$to"; cp -a "$LOCAL_CS/${path#cs}/." "$to/"; echo "$repo (local copy)" >> "$DIR/BUILD-INFO.txt"
  else git clone -q --depth 1 --branch "$ref" "$ORG/$repo.git" "$to" </dev/null; echo "$repo $(git -C "$to" rev-parse HEAD)" >> "$DIR/BUILD-INFO.txt"; fi
done <<'L'
cs-code|CS|cs
cs-common|CS|cs/common/common
cs-messaging|CS|cs/common/messaging
cs-services|CS|cs/services
cs-boundary|CS|cs/services/boundary
reg-code|REF|reg
reg-common|REF|reg/common/common
reg-rules|REF|reg/common/rules
reg-messaging|REF|reg/common/messaging
reg-services|REF|reg/services
reg-boundary|REF|reg/services/boundary
reg-admin|REF|admin
L
mvn8() { # log name, folder under src, then Maven arguments
  local log=$1 dir=$2; shift 2
  docker run --rm --name build-reg-admin -m "$MEM" -u "$(id -u):$(id -g)" -e HOME=/var/maven -e MAVEN_OPTS="-Xmx700m" \
    -v "$DIR/src":/src -v "$DIR/m2":/var/maven/.m2 -w "/src/$dir" "$IMAGE" \
    mvn -B -ntp -Duser.home=/var/maven -Dmaven.test.skip=true "$@" > "$DIR/$log" 2>&1 && return
  echo "$log FAILED"; grep -E '^\[ERROR\]|FAILURE' "$DIR/$log" | cut -c1-500 | sort -u | head -25; return 1
}
mvn8 cs-main.log cs -N install                              # CS's top build file, needed by Web Admin
mvn8 cs.log cs/services -pl ejbs/claim,ejbs/admin,ejbs/refdata,ejbs/search,ejbs/system,../common/common -am clean install
mvn8 reg-main.log reg -N install                            # Registry's top build file, needed by messaging
mvn8 reg-messaging.log reg/common/messaging clean install   # not a module of reg/services
mvn8 reg.log reg/services -pl ejbs/admin,ejbs/refdata,ejbs/search,ejbs/scheduler,ejbs/system -am clean install
mvn8 admin.log admin clean package
cp "$DIR"/src/admin/target/*.war "$DIR/web-admin.war"
grep -hE 'Total time|BUILD' "$DIR"/cs.log "$DIR"/reg.log "$DIR"/admin.log
(cd "$DIR" && sha256sum web-admin.war) >> "$DIR/BUILD-INFO.txt"; echo "reg-admin built"
