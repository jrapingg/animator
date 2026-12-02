#!/bin/bash
# After an agent turn, bundle the app into public/ and push when GitHub is connected.
cat >/dev/null

cd "$(dirname "$0")/../.." || exit 0

needs_publish() {
  [[ ! -f public/app.mjs ]] && return 0
  find src dev animator.css index.html extension.txt gleam.toml manifest.toml \
    -type f -newer public/app.mjs -print -quit 2>/dev/null | grep -q .
}

if needs_publish; then
  gleam dev publish || exit 0
fi

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo '{}'
  exit 0
fi

if ! git remote get-url origin >/dev/null 2>&1; then
  echo '{}'
  exit 0
fi

git add -- src public animator.css index.html extension.txt gleam.toml manifest.toml dev test grading AGENTS.md
if git diff --cached --quiet; then
  echo '{}'
  exit 0
fi

if [[ -z "$(git config user.name || true)" || -z "$(git config user.email || true)" ]]; then
  echo '{}'
  exit 0
fi

git commit -m "$(cat <<'EOF'
Publish the animator.

EOF
)" || true

git push || true
echo '{}'
exit 0
