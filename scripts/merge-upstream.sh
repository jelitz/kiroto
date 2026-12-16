#!/usr/bin/env bash
# cc-sdd 새 릴리스를 받아 우리가 고친 내용과 3자 병합한다.
# 우리가 고치지 않은 파일은 새 내용으로 바뀌고, 겹치는 곳은 충돌 표시가 남는다.
# 커밋하지 않은 변경이 있으면 멈춘다. 커밋은 사람이 확인한 뒤에 한다.
#
# 사용: scripts/merge-upstream.sh <태그>   예: scripts/merge-upstream.sh v3.1.1
set -euo pipefail

tag=${1:?받을 태그가 필요합니다}
repo=${UPSTREAM:-gotalab/cc-sdd}
cd "$(dirname "$0")/.."

if [ -n "$(git status --porcelain)" ]; then
  echo "커밋하지 않은 변경이 있습니다. 먼저 커밋하거나 치워 주세요." >&2
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/src"
gh api "repos/$repo/tarball/$tag" > "$work/src.tgz"
tar xzf "$work/src.tgz" -C "$work/src" --strip-components=1
raw="$work/src/tools/cc-sdd/templates"

bash scripts/render-upstream.sh upstream/cc-sdd "$work/base"
bash scripts/render-upstream.sh "$raw" "$work/new"

conflicts=0
while IFS= read -r f; do
  if [ ! -e "$work/new/$f" ]; then
    echo "upstream에서 없어짐: $f (지울지 직접 정하세요)"
  elif [ ! -e "$work/base/$f" ]; then
    if [ -e "$f" ]; then
      echo "양쪽에 새로 생김: $f (직접 비교하세요)"
    else
      mkdir -p "$(dirname "$f")" && cp "$work/new/$f" "$f" && echo "추가: $f"
    fi
  elif cmp -s "$work/base/$f" "$work/new/$f"; then
    :
  elif [ ! -e "$f" ]; then
    echo "우리가 지운 파일이 upstream에서 바뀜: $f"
  elif git merge-file -L kiroto -L "이전 cc-sdd" -L "cc-sdd $tag" "$f" "$work/base/$f" "$work/new/$f"; then
    echo "병합: $f"
  else
    echo "충돌: $f"
    conflicts=$((conflicts + 1))
  fi
done < <({ (cd "$work/base" && find . -type f); (cd "$work/new" && find . -type f); } | sed 's#^\./##' | sort -u)

rm -rf upstream/cc-sdd/agents upstream/cc-sdd/shared
mkdir -p upstream/cc-sdd/agents/claude-code-skills upstream/cc-sdd/shared/settings
cp -r "$raw/agents/claude-code-skills/skills" upstream/cc-sdd/agents/claude-code-skills/
cp -r "$raw/shared/settings/rules" "$raw/shared/settings/templates" upstream/cc-sdd/shared/settings/
cp "$work/src/LICENSE" upstream/cc-sdd/LICENSE
echo "$tag" > upstream/VERSION

echo
echo "충돌 파일 ${conflicts}개. 충돌을 정리하고 시험한 뒤 plugin.json의 version을 올려 커밋하세요."
