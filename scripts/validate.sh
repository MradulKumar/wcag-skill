#!/usr/bin/env bash
# CI + local check, for every skill under skills/: frontmatter is valid, references resolve,
# no orphan files, shared workflow copies are identical, no project-specific leakage.
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0; err() { echo "FAIL: $*" >&2; fail=1; }

for S in skills/*/; do
  S=${S%/}; N=$(basename "$S")

  # 1. SKILL.md frontmatter: name matches folder, description present and <= 1024 chars
  head -1 $S/SKILL.md | grep -qx -- '---' || err "$N: SKILL.md missing frontmatter"
  grep -qx "name: $N" $S/SKILL.md || err "$N: frontmatter name must be '$N' (match folder)"
  desc=$(grep -m1 '^description: ' $S/SKILL.md | sed 's/^description: //')
  [ -n "$desc" ] || err "$N: frontmatter description missing"
  [ ${#desc} -le 1024 ] || err "$N: description is ${#desc} chars (max 1024)"

  # 2. Every references/ and assets/ path mentioned in SKILL.md exists
  for p in $(grep -oE '(references|assets)/[A-Za-z0-9._-]+' $S/SKILL.md | sort -u); do
    [ -e "$S/$p" ] || err "$N: SKILL.md references missing file: $p"
  done

  # 3. Every reference/asset file is mentioned by SKILL.md (no orphans)
  for f in $S/references/*.md $S/assets/*; do
    [ -e "$f" ] || continue
    grep -q "$(basename "$f")" $S/SKILL.md || err "$N: orphan not linked from SKILL.md: $f"
  done

  # 4. Shared workflow must be identical in every skill (edit ios-wcag's, then copy)
  cmp -s skills/ios-wcag/references/audit-workflow.md $S/references/audit-workflow.md \
    || err "$N: audit-workflow.md differs from skills/ios-wcag copy"

  # 5. Swift asset parses (only where the toolchain exists)
  if [ -f $S/assets/AccessibilityHelpers.swift ] && command -v swiftc >/dev/null 2>&1; then
    swiftc -parse $S/assets/AccessibilityHelpers.swift || err "$N: AccessibilityHelpers.swift does not parse"
  fi
done

# 6. No project-specific leakage (extend this list via PRs if a proprietary name slips in)
if grep -rniE 'dario|mydario|lokalise|coralogix|gTWalsheim|mtbprograms' skills README.md CONTRIBUTING.md 2>/dev/null; then
  err "project-specific term found above — generalize it"
fi

# 7. Plugin manifests parse, and the marketplace plugin name matches plugin.json
for j in .claude-plugin/plugin.json .claude-plugin/marketplace.json; do
  python3 -c 'import json,sys; json.load(open(sys.argv[1]))' $j 2>/dev/null || err "$j missing or invalid JSON"
done
python3 -c 'import json; assert json.load(open(".claude-plugin/plugin.json"))["name"]==json.load(open(".claude-plugin/marketplace.json"))["plugins"][0]["name"]' 2>/dev/null \
  || err "plugin.json name != marketplace.json plugin name"

[ $fail -eq 0 ] && echo "OK"
exit $fail
