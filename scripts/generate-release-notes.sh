#!/usr/bin/env bash
set -euo pipefail

MODULE="${1:-}"
NEW_TAG="${2:-}"
PREV_TAG="${3:-}"
SCOPE="${4:-.}"
OUTPUT_FILE="${5:-}"

if [ -z "${OUTPUT_FILE}" ]; then
  echo "Usage: ${0} <module> <new-tag> <prev-tag-or-empty> <scope-path> <output-file>" >&2
  exit 1
fi

CALLER_DIR="${GITHUB_WORKSPACE:-$(pwd)}"

cd "${CALLER_DIR}"

REPO_NAME=$(basename -s .git "${CALLER_DIR}" 2>/dev/null || basename "${CALLER_DIR}")
MODULE_NAME="${MODULE:-${REPO_NAME}}"

if [ -n "${PREV_TAG}" ]; then
  RANGE="${PREV_TAG}..HEAD"
else
  RANGE=""
fi

if [ -n "${RANGE}" ]; then
  COMMIT_LIST=$(git log --no-merges --pretty=format:'%h %s%n%b' "${RANGE}" -- "${SCOPE}" || true)
  DIFF_STAT=$(git diff --stat "${RANGE}" -- "${SCOPE}" || true)
else
  COMMIT_LIST=$(git log --no-merges --pretty=format:'%h %s%n%b' -- "${SCOPE}" || true)
  DIFF_STAT=""
fi

INPUT_RAW="${COMMIT_LIST}"
if [ -n "${DIFF_STAT}" ]; then
  INPUT_RAW="${INPUT_RAW}

${DIFF_STAT}"
fi

MAX_CHARS=12000
if [ "${#INPUT_RAW}" -gt "${MAX_CHARS}" ]; then
  INPUT_RAW="${INPUT_RAW: -${MAX_CHARS}}"
fi

TODAY=$(date -u +%Y-%m-%d)

USER_CONTENT="Module: ${MODULE_NAME}
Tag: ${NEW_TAG}
Date: ${TODAY}

${INPUT_RAW}"

REQUEST_BODY=$(jq -n \
  --arg model "openai/gpt-4o-mini" \
  --arg system "You are a release-note writer for a Go library. Write concise, human-readable release notes. Use git-cliff style markdown: start with '## <module> <tag> (<date>)' using the module, tag, and date provided in the user message, then sections '### Added', '### Fixed', and '### Changed'. Omit empty groups. Each bullet should be a single user-facing sentence. Do not include commit hashes. Drop purely internal refactor entries. Output only the markdown." \
  --arg user "${USER_CONTENT}" \
  '{model: $model, messages: [{role: "system", content: $system}, {role: "user", content: $user}], max_tokens: 800}')

fallback() {
  if [ -n "${RANGE}" ]; then
    git log --no-merges --pretty=tformat:'* %s (%h)' "${RANGE}" -- "${SCOPE}" > "${OUTPUT_FILE}" || true
  else
    git log --no-merges --pretty=tformat:'* %s (%h)' -- "${SCOPE}" > "${OUTPUT_FILE}" || true
  fi
  exit 0
}

RESPONSE=$(curl -f -s -L \
  -X POST \
  -H "Authorization: Bearer ${GITHUB_TOKEN:-}" \
  -H "Content-Type: application/json" \
  -d "${REQUEST_BODY}" \
  https://models.github.ai/inference/chat/completions) || fallback

CONTENT=$(echo "${RESPONSE}" | jq -re '.choices[0].message.content' 2>/dev/null) || fallback

if [ -z "${CONTENT}" ]; then
  fallback
fi

printf '%s\n' "${CONTENT}" > "${OUTPUT_FILE}"
