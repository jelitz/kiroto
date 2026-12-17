# kiroto

Claude Code에서 요구사항, 설계, 작업 목록을 차례로 승인받은 뒤 구현하는 플러그인입니다. [cc-sdd](https://github.com/gotalab/cc-sdd) v3.1.0을 포크했습니다.

스펙을 승인할 때까지는 정해진 순서를 지킵니다. 구현 단계에서는 Claude가 작업 그래프를 보고 서브에이전트, 워크트리, 동적 워크플로, 에이전트 팀 중에서 알맞은 방식을 고릅니다. 검증 방법도 바뀐 코드에 맞춰 고릅니다.

## 설치하기

Claude Code에서 다음 명령을 실행합니다.

```
/plugin marketplace add jelitz/kiroto
/plugin install kiroto@kiroto
```

여러 작업을 워크트리로 나눠 구현하려면 프로젝트의 `.claude/settings.json`에 다음 설정을 넣으세요. 기본값에서는 새 워크트리가 원격 기본 브랜치에서 갈라지기 때문에 작업 중인 브랜치에만 있는 스펙과 커밋이 보이지 않습니다.

```json
{
  "worktree": { "baseRef": "head" }
}
```

`/kiroto-…` 명령 없이 작업할 때도 Claude가 `docs/steering/`의 프로젝트 맥락을 읽게 하려면 프로젝트의 `CLAUDE.md`에 다음 줄을 넣으세요. 스펙과 구현을 맡는 명령은 이 문서를 스스로 읽습니다. kiroto가 `CLAUDE.md`를 만들지는 않으므로 그 밖의 작업에는 문서를 읽으라는 지시가 없습니다.

```markdown
- 코드를 바꾸기 전에 `docs/steering/`의 `product.md`, `tech.md`, `structure.md`를 읽고 나머지 문서는 작업과 관련 있을 때만 읽는다
```

## 기능 만들기

만들고 싶은 기능을 평소처럼 말하면 Claude가 필요한 것을 물어보며 스펙을 함께 정리합니다. 직접 입력해야 하는 명령은 구현을 시작하는 `/kiroto-impl` 하나뿐입니다.

1. **말로 요청하기**: 예를 들어 "할 일 앱에 태그를 넣고 싶은데 어떻게 만들지 못 정했어"라고 말합니다. Claude가 기존 스펙을 고칠지, 새 스펙을 만들지, 스펙 없이 바로 구현할지 판단합니다. 스펙이 여러 개 필요하면 로드맵을 만듭니다. 그다음 모든 스펙을 한꺼번에 작성할지 첫 스펙부터 하나씩 승인하며 진행할지 묻습니다.
2. **단계마다 승인하기**: 스펙이 필요하면 Claude가 요구사항, 설계, 작업 목록을 차례로 작성합니다. 문서 하나가 끝날 때마다 승인 여부를 묻습니다. 승인하면 다음 문서로 넘어갑니다. 고칠 점을 말하면 문서를 고쳐서 다시 묻습니다.
3. **`/kiroto-impl` 입력하기**: 작업 목록을 승인한 뒤 메시지 맨 앞에 `/kiroto-impl <기능>`을 입력합니다. 이 단계에서는 Claude가 코드를 바꾸고 커밋하기 때문에 사용자만 시작할 수 있습니다. 작업이 모두 끝나면 Claude가 전체 검증까지 실행합니다.

특정 단계만 실행하거나 Claude가 스펙 정리를 시작하지 않을 때는 아래 명령을 입력합니다. `/kiroto-impl`을 뺀 나머지는 말로 요청해도 됩니다.

| 단계 | 명령 | 결과 |
|---|---|---|
| 프로젝트 맥락 정리 | `/kiroto-steering` | `docs/steering/` |
| 아이디어 정리 | `/kiroto-discovery <아이디어>` | `docs/specs/<기능>/brief.md` |
| 스펙 시작 | `/kiroto-spec-init <설명>` | `docs/specs/<기능>/spec.json` |
| 요구사항 | `/kiroto-spec-requirements <기능>` | `requirements.md` |
| 설계 | `/kiroto-spec-design <기능>` | `design.md` |
| 작업 목록 | `/kiroto-spec-tasks <기능>` | `tasks.md` |
| 구현 | `/kiroto-impl <기능>` | 코드, 테스트, 커밋 |
| 전체 검증 | `/kiroto-validate-impl <기능>` | GO 또는 NO-GO 판정 |
| 진행 상황 확인 | `/kiroto-spec-status <기능>` | 단계별 진행률과 다음 할 일 |

작은 기능이라면 `/kiroto-spec-quick <설명>`으로 스펙 단계를 한 번에 진행할 수 있습니다. 로드맵에 있는 스펙을 한꺼번에 만들려면 `/kiroto-spec-batch`를 실행합니다. 이 명령은 중간에 승인을 묻지 않고 모든 문서를 승인한 것으로 기록합니다. 구현을 시작하기 전에 문서를 검토하세요.

다른 플러그인에 같은 이름의 스킬이 있으면 `/kiroto:kiroto-impl`처럼 플러그인 이름을 붙여 호출합니다.

## cc-sdd와 다른 점

| 항목 | cc-sdd | kiroto |
|---|---|---|
| 구현 순서 | 작업을 한 번에 하나씩 | 파일이 겹치지 않는 작업은 동시에 진행할 수 있음. 방식은 Claude가 선택 |
| 작업 나누기 | 기반, 핵심, 통합, 검증 순서 | 순서는 같고, 핵심 작업을 사용자가 확인할 수 있는 결과 단위로 나눔. 가장 긴 의존 사슬을 점검 |
| 검증 방법 | 테스트, 빌드, 스모크 명령 중심 | 바뀐 코드에 맞는 방법과 도구를 선택하고 실제 동작까지 확인 |
| 리뷰 | 작업마다 새 리뷰어 | 위험한 작업은 하나씩, 작은 작업은 묶어서. 이전 회차 지적도 다시 확인 |
| 리뷰어 권한 | 제한 없음 | 편집 도구가 없는 에이전트 |
| 전체 검증 | 판정과 보고 | 부족한 부분을 `tasks.md` 끝에 새 작업으로 추가해 이어서 구현 |
| 기능 플래그 절차 | 동작이 바뀌는 작업마다 필수 | 없음. 실패하는 확인을 먼저 만드는 원칙은 유지 |
| 설치 위치 | 프로젝트마다 파일 복사 | 플러그인 하나. 프로젝트에는 스펙 문서만 생김 |

결과 단위로 작업을 나누는 방식과 부족한 작업을 덧붙이는 방식은 [spec-kit](https://github.com/github/spec-kit)에서, 이전 지적을 다시 확인하는 방식과 역할별 권한은 [sample-kiro-harness-hive](https://github.com/aws-samples/sample-kiro-harness-hive)에서 가져왔습니다.

## 지침 고치기

Claude가 구현 방식과 검증 방법을 고를 때 읽는 문서는 두 개입니다.

- [`rules/parallel-work.md`](rules/parallel-work.md): 어떤 작업에 어떤 병렬 방식이 어울리는지 예시로 설명합니다.
- [`rules/verification.md`](rules/verification.md): 무엇이 바뀌었을 때 어떤 방법으로 확인하는지 예시로 설명합니다.

두 문서의 표는 규칙이 아니라 예시입니다. 프로젝트에만 해당하는 내용은 이 파일을 고치지 말고 `docs/steering/`이나 프로젝트의 `CLAUDE.md`에 적습니다.

## cc-sdd 새 버전 반영하기

이 레포를 관리하는 사람을 위한 절차입니다. GitHub Actions가 매일 cc-sdd 릴리스를 확인합니다. 새 버전이 있으면 이슈를 열어 레포 소유자에게 할당합니다. 이슈에는 이 레포에서 고친 파일과 겹치는 변경이 적혀 있습니다.

1. 병합 스크립트를 실행합니다. 고치지 않은 파일은 새 버전으로 바뀌고 겹치는 곳에는 충돌 표시가 남습니다.

   ```bash
   bash scripts/merge-upstream.sh v3.1.1
   ```

2. 충돌을 정리하고 작은 프로젝트에서 `claude --plugin-dir <이 폴더>`로 시험합니다.
3. `.claude-plugin/plugin.json`의 `version`을 올립니다. 이 값이 바뀌어야 설치한 사람에게 업데이트가 전달됩니다.
4. 커밋하고 릴리스를 만듭니다.

cc-sdd에서 무엇을 고쳤는지 보려면 원본을 같은 구조로 변환해 비교합니다.

```bash
bash scripts/render-upstream.sh upstream/cc-sdd /tmp/cc-sdd
diff -r /tmp/cc-sdd/skills skills
diff -r /tmp/cc-sdd/templates templates
```

공개 레포에 60일 동안 활동이 없으면 GitHub가 예약 실행을 끕니다. 마지막 커밋에서 50일이 지나면 이를 알리는 이슈가 열립니다. 그때 커밋을 하나 올리면 됩니다.

## 라이선스

MIT 라이선스입니다. 원본인 cc-sdd의 저작권은 gotalab에 있습니다. 두 저작권 표시는 [`LICENSE`](LICENSE)에 있습니다.
