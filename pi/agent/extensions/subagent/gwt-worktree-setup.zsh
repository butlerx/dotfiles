#!/usr/bin/env zsh
# pets: symlink=~/.pi/agent/extensions/subagent/gwt-worktree-setup.zsh
# pets: package=zsh, package=git, package=jq
# Shared setup for native Pi and external CLI subagent worktrees.
# stdin: {repoRoot, worktreePath, ...}; stdout: {syntheticPaths: [...]}.
setopt err_exit pipe_fail
input=$(command cat)
repo=$(jq -er '.repoRoot | select(type == "string" and length > 0)' <<<"$input")
wt=$(jq -er '.worktreePath | select(type == "string" and length > 0)' <<<"$input")
[[ "$repo" == /* && "$wt" == /* && -d "$repo" && -d "$wt" ]] || {
  print -u2 'Worktree setup requires existing absolute repository/worktree paths'
  exit 1
}
repo=${repo:A}
wt=${wt:A}
source "${PETS_DIR:-$HOME/.dotfiles}/zsh.d/11-git-worktree-functions.zsh"
main=$(cd "$repo" && _gwt_main)
main=${main:A}
[[ "$wt" != "$repo" && "$wt" != "$main" ]] || {
  print -u2 'Refusing setup in the source checkout'; exit 1
}
source_git=$(git -C "$main" rev-parse --path-format=absolute --git-common-dir)
worktree_git=$(git -C "$wt" rev-parse --path-format=absolute --git-common-dir)
[[ "${source_git:A}" == "${worktree_git:A}" ]] || {
  print -u2 'Worktree belongs to a different repository'; exit 1
}

# Pi pre-links root node_modules before its hook. gwt gives pnpm/npm-workspace
# projects their own install: remove only that generated link, never tracked
# paths or a caller's unrelated dependency link.
link="$wt/node_modules"
target="$main/node_modules"
if [[ -n "$(_gwt_node_installer "$main")" && -L "$link" && "${link:A}" == "${target:A}" ]]; then
  if ! git -C "$wt" ls-files --error-unmatch node_modules &>/dev/null; then
    command rm -- "$link"
  fi
fi
if ! _gwt_setup_env "$main" "$wt" >&2; then
  print -u2 'Shared gwt worktree setup failed'
  exit 1
fi

# Include ignored helper paths too: gwt adds them to info/exclude. Git's
# --others omits tracked files, and --directory avoids enumerating dependencies.
git -C "$wt" ls-files --others --directory -z |
  jq -Rs 'split("\u0000") | map(select(length > 0) | rtrimstr("/"))
    | map(select(test("(^|/)(\\.env(\\..*)?|\\.cloudsmith|local\\.hcl|\\.envrc|\\.envrc\\.gwt|node_modules|\\.venv|vendor)$")))
    | {syntheticPaths: .}'
