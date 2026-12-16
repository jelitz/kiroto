#!/usr/bin/env bash
# cc-sdd에 아직 반영하지 않은 릴리스가 있으면 이슈를 연다. 레포 루트에서 실행한다.
# 내려받은 파일은 비교만 하고 실행하지 않는다.
#
# 환경변수: GH_TOKEN(issues: write), GITHUB_REPOSITORY, GITHUB_REPOSITORY_OWNER
#   UPSTREAM  감시할 레포. 기본 gotalab/cc-sdd
#   FORCE     "true"면 새 릴리스가 없어도 시험 이슈를 연다
#   DRY_RUN   값이 있으면 이슈를 여는 대신 제목과 본문을 출력한다
set -euo pipefail

upstream=${UPSTREAM:-gotalab/cc-sdd}
base=$(tr -d '[:space:]' < upstream/VERSION)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# 같은 제목의 이슈가 열려 있거나 닫혀 있으면 다시 열지 않는다.
open_issue() { # <제목> <본문 파일> <중복 확인 여부>
  if [ -n "${DRY_RUN:-}" ]; then
    printf '제목: %s\n\n' "$1"
    cat "$2"
    return
  fi
  if [ "$3" = yes ]; then
    local titles
    titles=$(gh issue list --repo "$GITHUB_REPOSITORY" --state all --limit 500 --json title --jq '.[].title')
    if grep -Fxq -- "$1" <<<"$titles"; then
      echo "이미 알림: $1"
      return
    fi
  fi
  gh issue create --repo "$GITHUB_REPOSITORY" --title "$1" --body-file "$2" --assignee "$GITHUB_REPOSITORY_OWNER"
}

# 공개 레포의 예약 실행은 60일 동안 활동이 없으면 꺼진다. 그 전에 알린다.
last_commit=$(git log -1 --format=%cs)
idle_days=$((($(date -u +%s) - $(git log -1 --format=%ct)) / 86400))
if [ "$idle_days" -ge 50 ]; then
  {
    echo "마지막 커밋은 ${last_commit}이고, 그 뒤 ${idle_days}일 동안 이 레포에 변경이 없었습니다."
    echo
    echo "GitHub는 공개 레포에 60일 동안 활동이 없으면 예약 실행을 끕니다. 꺼지면 cc-sdd 새 릴리스 알림도 오지 않습니다."
    echo
    echo "계속 받으려면 커밋을 하나 올려 주세요. 이미 꺼졌다면 Actions 탭의 Upstream release check에서 다시 켤 수 있습니다."
  } > "$work/idle.md"
  open_issue "cc-sdd 릴리스 감시가 곧 꺼집니다 (마지막 커밋 $last_commit)" "$work/idle.md" yes
fi

latest=$(gh api "repos/$upstream/releases/latest" --jq .tag_name)
pending=yes
[ "$latest" = "$base" ] && pending=no
if [ "$pending" = no ] && [ "${FORCE:-false}" != true ]; then
  echo "최신 상태: $latest 까지 반영했습니다"
  exit 0
fi

mkdir "$work/src"
gh api "repos/$upstream/tarball/$latest" > "$work/src.tgz"
tar xzf "$work/src.tgz" -C "$work/src" --strip-components=1

compared=yes
bash scripts/render-upstream.sh upstream/cc-sdd "$work/base"
bash scripts/render-upstream.sh "$work/src/tools/cc-sdd/templates" "$work/new" 2> "$work/render.log" || compared=no

: > "$work/overlap"; : > "$work/clean"; : > "$work/added"; : > "$work/removed"
if [ "$compared" = yes ]; then
  while IFS= read -r f; do
    if [ ! -e "$work/base/$f" ]; then
      echo "- \`$f\`" >> "$work/added"
    elif [ ! -e "$work/new/$f" ]; then
      echo "- \`$f\`" >> "$work/removed"
    elif cmp -s "$work/base/$f" "$work/new/$f"; then
      :
    elif [ ! -e "$f" ]; then
      echo "- \`$f\`: 이 레포에서는 지운 파일" >> "$work/overlap"
    elif cmp -s "$work/base/$f" "$f"; then
      echo "- \`$f\`" >> "$work/clean"
    else
      # git merge-file의 종료 코드는 충돌 개수다.
      n=0
      git merge-file -p "$f" "$work/base/$f" "$work/new/$f" > /dev/null 2>&1 || n=$?
      if [ "$n" = 0 ]; then
        echo "- \`$f\`: 자동 병합 가능" >> "$work/overlap"
      else
        echo "- \`$f\`: 충돌 ${n}곳" >> "$work/overlap"
      fi
    fi
  done < <({ (cd "$work/base" && find . -type f); (cd "$work/new" && find . -type f); } | sed 's#^\./##' | sort -u)
fi

section() { # <제목> <설명> <목록 파일>
  [ -s "$3" ] || return 0
  printf '\n## %s\n\n%s\n\n' "$1" "$2"
  cat "$3"
}

if [ "$pending" = yes ]; then
  title="cc-sdd $latest 릴리스: 반영 필요"
else
  title="[시험] cc-sdd 릴리스 알림 ($latest 반영 완료)"
fi

{
  if [ "$pending" = yes ]; then
    echo "cc-sdd에 새 릴리스 **$latest**가 나왔습니다. 이 레포는 \`$base\`까지 반영했습니다."
  else
    echo "알림이 오는지 확인하려고 연 시험 이슈입니다. 반영할 릴리스는 없습니다."
  fi
  echo
  echo "- 릴리스 노트: https://github.com/$upstream/releases/tag/$latest"
  if [ "$pending" = yes ]; then
    echo "- 전체 변경: https://github.com/$upstream/compare/$base...$latest"
  fi
  if [ "$compared" = no ]; then
    echo
    echo "cc-sdd의 폴더 구조가 바뀌어 파일을 비교하지 못했습니다. \`scripts/render-upstream.sh\`를 먼저 고쳐야 합니다."
  elif [ "$pending" = yes ] && ! [ -s "$work/overlap" ] && ! [ -s "$work/clean" ] && ! [ -s "$work/added" ] && ! [ -s "$work/removed" ]; then
    echo
    echo "이 레포가 쓰는 스킬, 규칙, 템플릿은 바뀌지 않았습니다. 아래 명령은 기록된 버전만 올립니다."
  fi
  section "우리가 고친 파일과 겹치는 변경" "내용을 확인해야 합니다." "$work/overlap"
  section "그대로 받아도 되는 변경" "이 레포에서 고치지 않은 파일입니다." "$work/clean"
  section "새로 생긴 파일" "필요한지 보고 받습니다." "$work/added"
  section "없어진 파일" "이 레포에서도 지울지 정합니다." "$work/removed"
  if [ "$pending" = yes ] && [ "$compared" = yes ]; then
    printf '\n## 반영 방법\n\n```\nbash scripts/merge-upstream.sh %s\n```\n\n' "$latest"
    echo "충돌을 정리하고 시험한 뒤 \`.claude-plugin/plugin.json\`의 버전을 올려 릴리스합니다."
  fi
} > "$work/body.md"

open_issue "$title" "$work/body.md" "$pending"
