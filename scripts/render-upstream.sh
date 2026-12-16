#!/usr/bin/env bash
# cc-sdd 원본 템플릿을 이 플러그인의 폴더 구조와 경로로 옮긴다.
# 경로와 스킬 이름(kiro-* → kiroto-*) 말고는 내용을 바꾸지 않는다. 우리가 고친 내용은 skills/ 와 templates/ 에만 있다.
#
# 사용: scripts/render-upstream.sh <원본 폴더> <출력 폴더>
#   원본 폴더: upstream/cc-sdd, 또는 cc-sdd 레포의 tools/cc-sdd/templates
set -euo pipefail

src=${1:?원본 폴더가 필요합니다}
out=${2:?출력 폴더가 필요합니다}

mkdir -p "$out"
cp -r "$src/agents/claude-code-skills/skills" "$out/skills"
cp -r "$src/shared/settings/templates" "$out/templates"

# cc-sdd 설치기처럼, 스킬이 shared-rules 로 적은 규칙을 그 스킬의 rules/ 에 넣는다.
for skill in "$out"/skills/*/SKILL.md; do
  rules=$(sed -n 's/^  shared-rules: *"\(.*\)" *$/\1/p' "$skill" | tr -d ' ' | tr ',' ' ')
  for rule in $rules; do
    mkdir -p "$(dirname "$skill")/rules"
    cp "$src/shared/settings/rules/$rule" "$(dirname "$skill")/rules/$rule"
  done
done

# 스킬 폴더 이름을 kiro-* 에서 kiroto-* 로 바꾼다.
for dir in "$out"/skills/kiro-*; do
  mv "$dir" "$out/skills/kiroto-${dir##*/kiro-}"
done

# 프로젝트에 설치되던 경로를 플러그인 경로로, 스펙 폴더를 docs/ 로, 본문의 스킬 이름을 kiroto-* 로 바꾼다.
find "$out" -type f \( -name '*.md' -o -name '*.json' \) -print0 |
  xargs -0 sed -i \
    -e 's#{{KIRO_DIR}}/settings/#${CLAUDE_PLUGIN_ROOT}/#g' \
    -e 's#{{KIRO_DIR}}#docs#g' \
    -e 's#\.claude/skills/#${CLAUDE_PLUGIN_ROOT}/skills/#g' \
    -e 's#\bkiro-#kiroto-#g'
