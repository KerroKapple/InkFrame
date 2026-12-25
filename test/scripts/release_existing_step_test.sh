#!/usr/bin/env bash
# release.yml publish 任务「check for existing release」一步的回归测试：
# 从 workflow 里原样取出这一步的 run 脚本，用假 gh 跑「Release 已存在 / 不存在」两种情况，
# 看写进 $GITHUB_OUTPUT 的是不是 exists=true / exists=false。
set -euo pipefail

WORKFLOW="$(cd "$(dirname "$0")" && pwd)/../../.github/workflows/release.yml"
FAILURES=0

pass() { echo "  ✅ $1"; }
fail() { echo "  ❌ $1"; FAILURES=$((FAILURES + 1)); }

TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR"' EXIT

# 取 id: existing 那一步 `run: |` 下面缩进更深的行，去掉公共缩进。
awk '
  /^[[:space:]]*id: existing[[:space:]]*$/ { in_step = 1; next }
  in_step && /^[[:space:]]*- name:/ { exit }
  in_step && !in_run && /^[[:space:]]*run: \|[[:space:]]*$/ {
    match($0, /^[[:space:]]*/); run_indent = RLENGTH; in_run = 1; next
  }
  in_run {
    match($0, /^[[:space:]]*/)
    if ($0 !~ /^[[:space:]]*$/ && RLENGTH <= run_indent) exit
    print
  }
' "$WORKFLOW" | sed -E 's/^ {10}//' > "$TMPDIR/step.sh"

echo "=== existing-release step ==="
if [[ -s "$TMPDIR/step.sh" ]]; then
  pass "step script extracted ($(wc -l < "$TMPDIR/step.sh") lines)"
else
  fail "no run block under id: existing"
fi

mkdir -p "$TMPDIR/bin"
cat > "$TMPDIR/bin/gh" <<'GH'
#!/usr/bin/env bash
echo "$*" >> "$GH_LOG"
[[ "$*" == "release view v9.9.9-test.1 --repo example/inkframe" ]] || exit 3
exit "$GH_STATUS"
GH
chmod +x "$TMPDIR/bin/gh"

for case in "0 exists=true" "1 exists=false"; do
  status="${case%% *}"
  want="${case#* }"
  out="$TMPDIR/out.$status"
  : > "$out"
  set +e
  PATH="$TMPDIR/bin:$PATH" GH_STATUS="$status" GH_LOG="$TMPDIR/gh.log" \
    GITHUB_REF_NAME=v9.9.9-test.1 GITHUB_REPOSITORY=example/inkframe GITHUB_OUTPUT="$out" \
    bash -e "$TMPDIR/step.sh" > /dev/null 2>&1
  ec=$?
  set -e
  [[ $ec -eq 0 ]] && pass "gh exit $status → step exit 0" || fail "gh exit $status → step exit $ec"
  [[ "$(cat "$out")" == "$want" ]] && pass "gh exit $status → $want" || fail "gh exit $status → '$(cat "$out")' (want $want)"
done

grep -q "release view v9.9.9-test.1 --repo example/inkframe" "$TMPDIR/gh.log" \
  && pass "step asks gh about this tag in this repo" || fail "step never called gh release view <tag> --repo <repo>"

exit $FAILURES
