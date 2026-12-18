#!/bin/sh

# Licensed to the Apache Software Foundation (ASF) under one or more
# contributor license agreements. See the NOTICE file distributed with
# this work for additional information regarding copyright ownership.
# The ASF licenses this file to You under the Apache License, Version 2.0.

set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
PROTOCOL=${1:-servlet}
ONLY_PARTITION=${2:-}

# The TomEE distribution under test. The default manifest and exclusions
# describe the EclipseLink-based Plume ZIP; another TOMEE_CLASSIFIER selects
# that distribution together with its platform-suite-<classifier>.tsv counts
# and exclusions/<classifier> overrides, when those exist.
TOMEE_CLASSIFIER=${TOMEE_CLASSIFIER:-plume}
case "$TOMEE_CLASSIFIER" in
  webprofile|microprofile|plus|plume) ;;
  *)
    echo "Unknown TOMEE_CLASSIFIER '$TOMEE_CLASSIFIER'; supported: webprofile, microprofile, plus, plume" >&2
    exit 2 ;;
esac
# The optional technologies the distribution declares (ts.jte javaee.level),
# which the signature test checks: plume and plus ship Jakarta Messaging and
# Batch, webprofile and microprofile do not. Their combined jakartaee-api jar
# still carries both APIs, so the signature test ignores those packages there.
BATCH_JMS_PACKAGES=",jakarta.batch.api,jakarta.batch.api.chunk,jakarta.batch.api.chunk.listener,jakarta.batch.api.listener,jakarta.batch.api.partition,jakarta.batch.operations,jakarta.batch.runtime,jakarta.batch.runtime.context,jakarta.jms"
case "$TOMEE_CLASSIFIER" in
  plume|plus) JAVAEE_LEVEL="web jms batch"; OPTIONAL_PACKAGES_TO_IGNORE="" ;;
  *) JAVAEE_LEVEL="web"; OPTIONAL_PACKAGES_TO_IGNORE="$BATCH_JMS_PACKAGES" ;;
esac

# TOMEE_VERSION points the suite at a specific TomEE build -- typically one
# environment/tomee/build-tomee.sh produced from a tag or branch. Unset, the
# pom's default snapshot version applies.
MANIFEST="$SCRIPT_DIR/platform-suite.tsv"
# A classifier-specific manifest carries only the rows that differ; merge it
# over the base manifest by partition id.
OVERRIDES="$SCRIPT_DIR/platform-suite-$TOMEE_CLASSIFIER.tsv"
if [ -f "$OVERRIDES" ]; then
  MERGED=$(mktemp "${TMPDIR:-/tmp}/platform-suite.XXXXXX")
  trap 'rm -f "$MERGED"' EXIT HUP INT TERM
  awk -F'\t' '
    NR == FNR { if ($0 !~ /^(#|$)/) override[$1] = $0; next }
    { print ($1 in override ? override[$1] : $0) }
  ' "$OVERRIDES" "$MANIFEST" > "$MERGED"
  MANIFEST="$MERGED"
fi

# TCK_EXCLUSIONS=reviewed (the default) applies the reviewed exclusion list of
# each partition and expects the post-exclusion class count. TCK_EXCLUSIONS=none
# runs every web-tagged class of the partition, expects the source class count,
# and records failing tests in the reports instead of failing the build, so a
# run shows the complete compatibility picture; the class count guard still
# fails a run that did not execute the whole partition. CI runs the Platform
# catalog this way.
TCK_EXCLUSIONS=${TCK_EXCLUSIONS:-reviewed}
case "$TCK_EXCLUSIONS" in
  reviewed|none) ;;
  *)
    echo "Unknown TCK_EXCLUSIONS '$TCK_EXCLUSIONS'; supported: reviewed, none" >&2
    exit 2 ;;
esac

if [ "$PROTOCOL" != "servlet" ] && [ "$PROTOCOL" != "javatest" ]; then
  echo "Unknown protocol '$PROTOCOL'; supported protocols: servlet, javatest" >&2
  exit 2
fi

# Select free ports once at branch start; all partitions in the loop run
# sequentially on one node so a single selection covers them. Each preferred
# port avoids the ones already chosen. The validate-phase guards inside each
# mvnw run then assert these chosen ports immediately before servers start.
SELECT_PORT="$ROOT_DIR/environment/ports/select-free-port.sh"
TOMEE_HTTP_PORT=$(sh "$SELECT_PORT" 8080)
TOMEE_HTTPS_PORT=$(sh "$SELECT_PORT" 8443 "$TOMEE_HTTP_PORT")
TOMEE_SHUTDOWN_PORT=$(sh "$SELECT_PORT" 8005 "$TOMEE_HTTP_PORT" "$TOMEE_HTTPS_PORT")
TCK_DERBY_PORT=$(sh "$SELECT_PORT" 1527 "$TOMEE_HTTP_PORT" "$TOMEE_HTTPS_PORT" "$TOMEE_SHUTDOWN_PORT")
TCK_HARNESS_LOG_PORT=$(sh "$SELECT_PORT" 2000 "$TOMEE_HTTP_PORT" "$TOMEE_HTTPS_PORT" "$TOMEE_SHUTDOWN_PORT" "$TCK_DERBY_PORT")
echo "Using ports: http=$TOMEE_HTTP_PORT https=$TOMEE_HTTPS_PORT shutdown=$TOMEE_SHUTDOWN_PORT derby=$TCK_DERBY_PORT harness-log=$TCK_HARNESS_LOG_PORT"

# Build the shared modules once so the per-partition runs can skip -am and
# not rebuild the unchanged reactor every iteration.
"$ROOT_DIR/mvnw" -B -ntp -pl tomee-porting -am install </dev/null

TAB=$(printf '\t')
while IFS="$TAB" read -r partition artifact protocol groups source_classes expected_classes test_pattern; do
  case "$partition" in
    ''|'#'*) continue ;;
  esac
  [ "$protocol" = "$PROTOCOL" ] || continue
  [ -z "$ONLY_PARTITION" ] || [ "$partition" = "$ONLY_PARTITION" ] || continue

  failure_ignore=false
  if [ "$TCK_EXCLUSIONS" = none ]; then
    exclusions_file="$SCRIPT_DIR/exclusions/none.txt"
    expected_classes=$source_classes
    failure_ignore=true
    # TCK bugs with a challenge are excluded in every mode; whole-class
    # entries reduce the expected class count.
    if [ -f "$SCRIPT_DIR/exclusions/tck-challenges/$partition.txt" ]; then
      exclusions_file="$SCRIPT_DIR/exclusions/tck-challenges/$partition.txt"
      challenged_classes=$(grep -vE '^[[:space:]]*(#|$)' "$exclusions_file" | grep -vc '#' || true)
      expected_classes=$((source_classes - challenged_classes))
    fi
  else
    exclusions_file="$SCRIPT_DIR/exclusions/$partition.txt"
    if [ -f "$SCRIPT_DIR/exclusions/$TOMEE_CLASSIFIER/$partition.txt" ]; then
      exclusions_file="$SCRIPT_DIR/exclusions/$TOMEE_CLASSIFIER/$partition.txt"
    fi
  fi

  echo "Running $partition: $artifact ($groups; classifier: $TOMEE_CLASSIFIER; exclusions: $TCK_EXCLUSIONS; source: $source_classes, expected: $expected_classes)"
  report_dir="$SCRIPT_DIR/run/target/failsafe-reports/$partition"
  rm -rf "$report_dir"
  "$ROOT_DIR/mvnw" \
    -pl runner-webprofile/run \
    ${TOMEE_VERSION:+"-Dtomee.version=$TOMEE_VERSION"} \
    "-Dtomee.classifier=$TOMEE_CLASSIFIER" \
    "-Dtck.artifact=$artifact" \
    "-Dtck.partition=$partition" \
    "-Dtck.protocol=$protocol" \
    "-Dtck.javaee.level=$JAVAEE_LEVEL" \
    "-Dtck.optional.tech.packages.to.ignore.extra=$OPTIONAL_PACKAGES_TO_IGNORE" \
    "-Dtck.groups=$groups" \
    "-Dtck.test=$test_pattern" \
    "-Dtck.exclusions.file=$exclusions_file" \
    "-Dmaven.test.failure.ignore=$failure_ignore" \
    "-Dtomee.http.port=$TOMEE_HTTP_PORT" \
    "-Dtomee.https.port=$TOMEE_HTTPS_PORT" \
    "-Dtomee.shutdown.port=$TOMEE_SHUTDOWN_PORT" \
    "-Dtck.derby.port=$TCK_DERBY_PORT" \
    "-Dtck.harness.log.port=$TCK_HARNESS_LOG_PORT" \
    verify </dev/null

  actual_classes=0
  if [ -d "$report_dir" ]; then
    actual_classes=$(find "$report_dir" -type f -name 'TEST-*.xml' | wc -l | tr -d ' ')
  fi
  if [ "$actual_classes" != "$expected_classes" ]; then
    echo "Suite scope mismatch for $partition: expected $expected_classes classes, ran $actual_classes" >&2
    exit 1
  fi
done < "$MANIFEST"
