#!/usr/bin/env bash
# Build SOLA Community Server (CS) and Web Admin from the ILIS-Development forks on GitHub, with an empty library cache. Needs git and Docker.
# Usage: build-from-github.sh <new folder> [maven settings file]      Result: <new folder>/cs-services.ear and BUILD-INFO.txt
# To test unpublished changes, set LOCAL_SRC to a folder holding wa/ and cs/; nothing is then downloaded from GitHub.
# Tests are skipped (47 of 85 already fail in FAO's original code). Nothing outside the new folder is changed.
set -euo pipefail
DIR=${1:?new folder}; SETTINGS=${2:-}; REF=${REF:-master}; MEM=${MEM:-1500m}; LOCAL_SRC=${LOCAL_SRC:-}
ORG=https://github.com/ILIS-Development
IMAGE=maven@sha256:99e61abcff91a9b1333463bd8451fb18495d6eba9250ac66a338b518f8278320   # 3.9-eclipse-temurin-21
[ ! -e "$DIR" ] || { echo "$DIR already exists; choose a new folder"; exit 1; }
mkdir -p "$DIR/m2"; DIR=$(cd "$DIR" && pwd); [ -z "$SETTINGS" ] || cp "$SETTINGS" "$DIR/m2/settings.xml"
{ echo "Built from ${LOCAL_SRC:-$ORG ($REF)}, $(date -u +%FT%TZ)"; echo "Maven image: $IMAGE"; echo "Maven settings file: ${SETTINGS:-none}"; } > "$DIR/BUILD-INFO.txt"
[ -z "$LOCAL_SRC" ] || { mkdir "$DIR/src"; cp -a "$LOCAL_SRC/." "$DIR/src/"; }
# our repository | folder (the layout the Maven files expect)
while IFS='|' read -r repo path; do
  [ -z "$LOCAL_SRC" ] || continue
  git clone -q --depth 1 --branch "$REF" "$ORG/$repo.git" "$DIR/src/$path" </dev/null
  echo "$repo $(git -C "$DIR/src/$path" rev-parse HEAD)" | tee -a "$DIR/BUILD-INFO.txt"
done <<'L'
wa-code|wa
wa-common|wa/common/common
wa-messaging|wa/common/messaging
wa-services|wa/services
wa-clients|wa/clients
cs-code|cs
cs-common|cs/common/common
cs-messaging|cs/common/messaging
cs-services|cs/services
cs-boundary|cs/services/boundary
L
for app in wa cs; do      # Web Admin first: the CS package includes it
  docker run --rm -m "$MEM" -u "$(id -u):$(id -g)" -e HOME=/var/maven -e MAVEN_OPTS="-Xmx700m" -v "$DIR/src/$app":/src -v "$DIR/m2":/var/maven/.m2 -w /src \
    "$IMAGE" mvn -B -ntp -Duser.home=/var/maven -Dmaven.test.skip=true clean install > "$DIR/$app.log" 2>&1 \
    || { echo "$app FAILED"; grep -E '^\[ERROR\]' "$DIR/$app.log" | cut -c1-400 | sort -u | head -15; exit 1; }
  echo "$app built: $(grep 'Total time' "$DIR/$app.log")"
done
cp "$DIR/src/cs/services/services-ear/target/sola-cs-services-ear.ear" "$DIR/cs-services.ear"
(cd "$DIR" && sha256sum cs-services.ear | tee -a BUILD-INFO.txt)
