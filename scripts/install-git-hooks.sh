#!/usr/bin/env bash
# One-time setup: make git run the secret guard before every commit.
set -e
root="$(git rev-parse --show-toplevel)"
git -C "$root" config core.hooksPath scripts/git-hooks
chmod +x "$root/scripts/git-hooks/pre-commit" "$root/scripts/security-scan.sh"
echo "Git hooks installed: commits are now scanned for secrets."
