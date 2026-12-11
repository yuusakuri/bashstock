#!/usr/bin/env bash
# @file git
# @brief Git repositories, history, configuration, remotes, Gerrit uploads, Sourcetree, and Git Credential Manager.
# @description Functions wrap one git command each; git.commit.edit-via-rebase stops an interactive rebase at one commit without an editor. Git Credential Manager comes from its GitHub releases, and Sourcetree from Homebrew on macOS.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2234,SC2317,SC2319,SC2329

# @description Mark exactly one requested commit for editing in a Git rebase todo file.
# @internal
_git.sequence-editor() {
  if [[ "$#" -ne 1 || -z "${BASHSTOCK_GIT_EDIT_COMMIT:-}" ]] ||
    ! [[ "${BASHSTOCK_GIT_EDIT_COMMIT}" =~ ^[0-9a-f]{40}([0-9a-f]{24})?$ ]]; then
    return 64
  fi
  local file="$1" line='' candidate='' selected='' matches='0'
  _file.require-existing "${file}" || return "$?"
  while IFS= read -r line || [[ -n "${line}" ]]; do
    if [[ "${line}" =~ ^(pick|p)[[:space:]]+([0-9a-f]+)([[:space:]]|$) ]]; then
      candidate="${BASH_REMATCH[2]}"
      if [[ "${BASHSTOCK_GIT_EDIT_COMMIT:0:${#candidate}}" == "${candidate}" ]]; then
        selected="${candidate}"
        matches=$((matches + 1))
      fi
    fi
  done <"${file}"
  [[ "${matches}" -eq 1 ]] || return 65
  file.replace-text "${file}" "^(pick|p)[[:space:]]+${selected}" "edit ${selected}"
}

# @description Start an interactive rebase that stops at one non-merge commit for editing.
#
# The todo list is prepared automatically, so Git stops at the commit without
# opening an editor. Amend it and run git rebase --continue afterwards.
#
# A commit followed by a merge commit is refused, because the rebase would
# flatten that merge.
#
# @arg $1 string Root or single-parent commit that is an ancestor of HEAD, with no merge commit after it.
# @arg $2 string Optional Git working tree. Defaults to the current directory.
# @exitcode 0 The rebase stopped at the commit.
# @exitcode 64 The revision is empty, starts with a dash, or the argument count is wrong.
# @exitcode 65 The revision is not a commit, not an ancestor of HEAD, a merge commit, or followed by a merge commit.
# @exitcode 66 The directory is not a Git working tree.
# @exitcode 69 Git is unavailable.
# @exitcode 75 Git could not read the commit's parents.
# @exitcode other The status of git rebase.
# @example
#   git.commit.edit-via-rebase HEAD~3
#   git commit --amend --no-edit --author 'Alice <alice@example.com>'
#   git rebase --continue
git.commit.edit-via-rebase() {
  if [[ "$#" -lt 1 || "$#" -gt 2 ]] ||
    ! _string.require-non-empty-line "$1" ||
    [[ "$1" == -* ]]; then
    _arg.invalid
    return 64
  fi

  local revision="$1"
  local directory="${2:-.}"
  local commit=''
  local record=''
  local parts=()
  local parent=''
  local editor=''
  printf -v editor '%q %q --internal-git-sequence-editor' "${BASH}" "${_BASHSTOCK_FILE}"

  shell.command.require git || return "$?"
  if [[ -z "${directory}" || ! -d "${directory}" ]]; then
    return 66
  fi
  if [[ "$(command git -C "${directory}" rev-parse \
    --is-inside-work-tree 2>/dev/null)" != 'true' ]]; then
    return 66
  fi

  commit="$(command git -C "${directory}" rev-parse \
    --verify "${revision}^{commit}" 2>/dev/null)" || return 65
  if ! ( [[ "${commit}" =~ ^[0-9a-f]{40}([0-9a-f]{24})?$ ]] ); then
    return 65
  fi
  command git -C "${directory}" merge-base \
    --is-ancestor "${commit}" HEAD >/dev/null 2>&1 || return 65
  # A plain rebase would flatten later merges, so such histories are refused.
  if [[ -n "$(command git -C "${directory}" rev-list \
    --merges -n 1 "${commit}..HEAD" 2>/dev/null)" ]]; then
    return 65
  fi

  record="$(command git -C "${directory}" rev-list \
    --parents -n 1 "${commit}" 2>/dev/null)" || return 75
  IFS=' ' read -r -a parts <<<"${record}"
  case "${#parts[@]}" in
    1)
      BASHSTOCK_GIT_EDIT_COMMIT="${commit}" \
        GIT_SEQUENCE_EDITOR="${editor}" \
        command git -C "${directory}" rebase -i --root
      ;;
    2)
      parent="${parts[1]}"
      BASHSTOCK_GIT_EDIT_COMMIT="${commit}" \
        GIT_SEQUENCE_EDITOR="${editor}" \
        command git -C "${directory}" rebase -i "${parent}"
      ;;
    *)
      return 65
      ;;
  esac
}

# @description Run a Git command in a working directory.
# @internal
_git.run-in-directory() { [[ "$#" -ge 2 && -d "$1" ]] || return 64; local directory="$1"; shift; command git -C "$directory" "$@"; }

# @description Require operands that Git cannot read as options: not empty and not starting with -.
# @internal
_git.require-operands() {
  local operand=''
  for operand in "$@"; do
    [[ -n "${operand}" && "${operand}" != -* ]] || return 64
  done
}

# @description Clone a repository with depth one.
#
# @arg $1 string Repository URL.
# @arg $2 string Optional output directory. Defaults to the name Git derives from the URL.
# @option --branch <BRANCH> Branch or tag to check out.
# @exitcode 0 The repository was cloned.
# @exitcode 64 The arguments are invalid.
# @exitcode other The status of git clone.
# @example
#   git.clone-shallow https://github.com/reconquest/shdoc.git --branch v1.4 vendor/shdoc
git.clone-shallow() { [[ "$#" -ge 1 && "$#" -le 4 ]] || { _arg.invalid; return 64; }; local url="$1" dir='' branch='' args=(); shift; while [[ "$#" -gt 0 ]]; do case "$1" in --branch) [[ "$#" -ge 2 ]] || { _arg.invalid; return 64; }; branch="$2"; shift 2 ;; *) [[ -z "$dir" ]] || { _arg.invalid; return 64; }; dir="$1"; shift ;; esac; done; args=(clone --depth 1); [[ -n "$branch" ]] && args+=(--branch "$branch"); args+=("$url"); [[ -n "$dir" ]] && args+=("$dir"); command git "${args[@]}"; }

# @description List the named arguments of git.clone-shallow.
# @internal
_git.clone-shallow-args() {
  if [[ -z "${1-}" ]]; then printf '%s\n' --branch; fi
}

# @description Abort an in-progress rebase.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The rebase was aborted.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of git rebase.
# @example
#   git.rebase-abort "${HOME}/src/project"
git.rebase-abort() { [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${1:-.}" rebase --abort; }

# @description Continue an in-progress rebase.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The rebase continued.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of git rebase.
# @example
#   git add README.md && git.rebase-continue
git.rebase-continue() { [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${1:-.}" rebase --continue; }

# @description Amend the last commit without changing its message.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The commit was amended.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of git commit.
# @example
#   git add README.md && git.commit.amend
git.commit.amend() { [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${1:-.}" commit --amend --no-edit; }

# @description Create a commit with a message.
#
# @arg $1 string Commit message.
# @arg $2 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The commit was created.
# @exitcode 64 The argument count is not one or two.
# @exitcode other The status of git commit.
# @example
#   git add README.md && git.commit.create 'docs: describe the installer'
git.commit.create() { [[ "$#" -ge 1 && "$#" -le 2 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${2:-.}" commit -m "$1"; }

# @description Remove the last commit while keeping its changes staged.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The commit was removed.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of git reset.
# @example
#   git.commit.uncommit
git.commit.uncommit() { [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${1:-.}" reset --soft HEAD^; }

# @description Write the current branch name.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @stdout The short name of the checked-out branch.
# @exitcode 0 The branch name was written.
# @exitcode 1 HEAD is detached or the directory is not a repository.
# @exitcode 64 More than one argument was given.
# @example
#   branch="$(git.branch.current)"
git.branch.current() { [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }; local branch=''; branch="$(_git.run-in-directory "${1:-.}" symbolic-ref --quiet --short HEAD 2>/dev/null)" || return 1; [[ -n "$branch" ]] && printf '%s\n' "$branch"; }

# @description Create a branch at a starting revision.
#
# @arg $1 string New branch name that git check-ref-format --branch accepts.
# @arg $2 string Optional starting revision. Defaults to HEAD.
# @arg $3 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The branch was created.
# @exitcode 64 The argument count is not one to three, the name is invalid, or a value starts with -.
# @exitcode other The status of git branch.
# @example
#   git.branch.create release/1.2 v1.2.0
git.branch.create() {
  [[ "$#" -ge 1 && "$#" -le 3 ]] || { _arg.invalid; return 64; }
  # A name such as -D would make git branch delete a branch instead.
  _git.require-operands "$1" "${2:-HEAD}" || { _arg.invalid; return 64; }
  command git check-ref-format --branch "$1" >/dev/null 2>&1 || { _arg.invalid; return 64; }
  _git.run-in-directory "${3:-.}" branch "$1" "${2:-HEAD}"
}

# @description List local and remote-tracking branches.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @stdout The output of git branch -a.
# @exitcode 0 The branches were written.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of git branch.
# @example
#   git.branch.list
git.branch.list() { [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${1:-.}" branch -a; }

# @description Show file names changed between two revisions.
#
# @arg $1 string Base revision.
# @arg $2 string Optional target revision. Defaults to HEAD.
# @arg $3 string Optional repository directory. Defaults to the current directory.
# @stdout One changed path per line.
# @exitcode 0 The paths were written.
# @exitcode 64 The argument count is not one to three.
# @exitcode other The status of git diff.
# @example
#   git.diff.files origin/main
git.diff.files() { [[ "$#" -ge 1 && "$#" -le 3 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${3:-.}" diff --name-only "$1" "${2:-HEAD}"; }

# @description Show a patch between two revisions.
#
# @arg $1 string Base revision.
# @arg $2 string Optional target revision. Defaults to HEAD.
# @arg $3 string Optional repository directory. Defaults to the current directory.
# @stdout The unified diff.
# @exitcode 0 The patch was written.
# @exitcode 64 The argument count is not one to three.
# @exitcode other The status of git diff.
# @example
#   git.diff.patch v1.0.0 v1.1.0 > changes.patch
git.diff.patch() { [[ "$#" -ge 1 && "$#" -le 3 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${3:-.}" diff "$1" "${2:-HEAD}"; }

# @description Show the patch for uncommitted tracked changes.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @stdout The unified diff of staged and unstaged tracked changes.
# @exitcode 0 The patch was written.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of git diff.
# @example
#   git.diff.uncommitted-patch > work.patch
git.diff.uncommitted-patch() { [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${1:-.}" diff HEAD; }

# @description Show file names changed by uncommitted tracked changes.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @stdout One changed path per line.
# @exitcode 0 The paths were written.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of git diff.
# @example
#   git.diff.uncommitted-files
git.diff.uncommitted-files() { [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${1:-.}" diff --name-only HEAD; }

# @description Show the patch introduced by the latest commit.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @stdout The unified diff of HEAD.
# @exitcode 0 The patch was written.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of git show.
# @example
#   git.diff.latest-patch > latest.patch
git.diff.latest-patch() { [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${1:-.}" show --format= --patch HEAD; }

# @description Show file names changed by the latest commit.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @stdout One changed path per line.
# @exitcode 0 The paths were written.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of git show.
# @example
#   git.diff.latest-files
git.diff.latest-files() { [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${1:-.}" show --format= --name-only HEAD; }

# @description Write the unified diff that one commit introduced.
#
# The commit is fetched from REMOTE only when the repository lacks it, and it
# is compared with its first parent, or with the empty tree for a root commit.
# In a shallow clone, a parent beyond the shallow boundary is fetched as well.
#
# @arg $1 string Commit to show.
# @arg $2 string Optional remote to fetch a missing commit from. Defaults to origin.
# @arg $3 string Optional repository directory. Defaults to the current directory.
# @stdout The unified diff of the commit.
# @exitcode 0 The patch was written.
# @exitcode 64 The arguments are invalid.
# @exitcode 74 The empty tree could not be computed.
# @exitcode other The status of the git command that failed.
# @example
#   git.commit.patch 3ce3b61 > fix.patch
git.commit.patch() {
  [[ "$#" -ge 1 && "$#" -le 3 && -n "$1" ]] || { _arg.invalid; return 64; }
  local revision="$1" remote="${2:-origin}" directory="${3:-.}" parent='' empty_tree='' object=''
  _git.require-commit "${revision}" "${remote}" "${directory}" || return "$?"
  # The commit object names its parents even at a shallow boundary, where
  # rev-parse would report none.
  object="$(_git.run-in-directory "${directory}" cat-file commit "${revision}")" || return "$?"
  parent="$(awk '/^$/ { exit } $1 == "parent" { print $2; exit }' <<<"${object}")"
  if [[ -n "${parent}" ]]; then
    _git.require-commit "${parent}" "${remote}" "${directory}" || return "$?"
  else
    empty_tree="$(_git.run-in-directory "${directory}" hash-object -t tree /dev/null)" || return 74
    parent="${empty_tree}"
  fi
  _git.run-in-directory "${directory}" diff "${parent}" "${revision}"
}

# @description Make a commit available locally, fetching it from a remote only when it is missing.
# @internal
# @exitcode 1 The remote does not provide the commit either.
# @exitcode 69 The fetch from the remote failed.
_git.require-commit() {
  [[ "$#" -eq 3 ]] || return 64
  local revision="$1" remote="$2" directory="$3"
  _git.require-operands "${revision}" "${remote}" || return 64
  _git.run-in-directory "${directory}" cat-file -e "${revision}^{commit}" 2>/dev/null && return 0
  _git.run-in-directory "${directory}" fetch "${remote}" "${revision}" || return 69
  if ! _git.run-in-directory "${directory}" cat-file -e "${revision}^{commit}" 2>/dev/null; then
    _console.write-error "Commit ${revision} is not available from ${remote}."
    return 1
  fi
}

# @description Revert a commit without creating a commit.
#
# @arg $1 string Optional commit to revert. Defaults to HEAD.
# @arg $2 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The changes were reverted in the working tree and index.
# @exitcode 64 More than two arguments were given.
# @exitcode other The status of git revert.
# @example
#   git.commit.revert-without-commit 3ce3b61
git.commit.revert-without-commit() { [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${2:-.}" revert --no-commit "${1:-HEAD}"; }

# @description Revert a commit and create the revert commit.
#
# @arg $1 string Optional commit to revert. Defaults to HEAD.
# @arg $2 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The revert commit was created.
# @exitcode 64 More than two arguments were given.
# @exitcode other The status of git revert.
# @example
#   git.commit.revert 3ce3b61
git.commit.revert() { [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${2:-.}" revert "${1:-HEAD}"; }

# @description Fetch one remote or all remotes.
#
# @arg $1 string Optional remote. Defaults to every remote.
# @arg $2 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The fetch finished.
# @exitcode 64 More than two arguments were given.
# @exitcode other The status of git fetch.
# @example
#   git.fetch upstream
git.fetch() { [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }; local remote="${1:-}" directory="${2:-.}"; if [[ -n "$remote" ]]; then _git.run-in-directory "$directory" fetch "$remote"; else _git.run-in-directory "$directory" fetch --all; fi; }

# @description Convert a shallow clone into a complete history.
#
# @arg $1 string Optional remote to fetch. Defaults to every remote.
# @arg $2 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The history is complete.
# @exitcode 64 More than two arguments were given.
# @exitcode 66 The repository has no remote.
# @exitcode other The status of the git command that failed.
# @example
#   git.fetch-unshallow origin
git.fetch-unshallow() {
  [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }
  local directory="${2:-.}" remote='' remotes=''
  if [[ -n "${1:-}" ]]; then
    remotes="$1"
  else
    remotes="$(_git.run-in-directory "${directory}" remote)" || return "$?"
    [[ -n "${remotes}" ]] || return 66
  fi
  while IFS= read -r remote; do
    _git.require-operands "${remote}" || { _arg.invalid; return 64; }
    # Only the first fetch can unshallow; later remotes complete normally.
    if [[ "$(_git.run-in-directory "${directory}" rev-parse --is-shallow-repository)" == true ]]; then
      _git.run-in-directory "${directory}" fetch --unshallow "${remote}" || return "$?"
    else
      _git.run-in-directory "${directory}" fetch "${remote}" || return "$?"
    fi
  done <<<"${remotes}"
}

# @description Show a stash patch.
#
# @arg $1 string Optional stash. Defaults to stash@{0}.
# @arg $2 string Optional repository directory. Defaults to the current directory.
# @stdout The unified diff of the stash.
# @exitcode 0 The patch was written.
# @exitcode 64 More than two arguments were given.
# @exitcode other The status of git stash.
# @example
#   git.stash.patch 'stash@{1}'
git.stash.patch() { [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${2:-.}" stash show --patch "${1:-stash@{0}}"; }

# @description Save tracked changes and untracked files in a new stash.
#
# @arg $1 string Optional stash message.
# @arg $2 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The changes were stashed.
# @exitcode 64 More than two arguments were given.
# @exitcode other The status of git stash.
# @example
#   git.stash.push 'before rebase'
git.stash.push() {
  [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }
  local directory="${2:-.}"
  local arguments=(stash push --include-untracked)
  [[ -z "${1:-}" ]] || arguments+=(-m "$1")
  _git.run-in-directory "${directory}" "${arguments[@]}"
}

# @description Apply and remove a stash.
#
# @arg $1 string Optional stash. Defaults to stash@{0}.
# @arg $2 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The stash was applied and removed.
# @exitcode 64 More than two arguments were given.
# @exitcode other The status of git stash.
# @example
#   git.stash.pop
git.stash.pop() { [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${2:-.}" stash pop "${1:-stash@{0}}"; }

# @description Delete a stash.
#
# @arg $1 string Optional stash. Defaults to stash@{0}.
# @arg $2 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The stash was deleted.
# @exitcode 64 More than two arguments were given.
# @exitcode other The status of git stash.
# @example
#   git.stash.drop 'stash@{2}'
git.stash.drop() { [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${2:-.}" stash drop "${1:-stash@{0}}"; }

# @description Reset a working tree to a revision.
#
# @arg $1 string Revision to reset to.
# @arg $2 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The working tree and index match the revision.
# @exitcode 64 The argument count is not one or two.
# @exitcode other The status of git reset.
# @example
#   git.fetch origin && git.reset origin/main
git.reset() { [[ "$#" -ge 1 && "$#" -le 2 ]] || { _arg.invalid; return 64; }; _git.require-operands "$1" || { _arg.invalid; return 64; }; _git.run-in-directory "${2:-.}" reset --hard "$1" --; }

# @description Update a branch from a remote with rebase.
#
# @arg $1 string Optional remote branch to pull. Defaults to the current branch.
# @arg $2 string Optional remote. Defaults to origin.
# @arg $3 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The branch was updated.
# @exitcode 1 No branch was given and HEAD is detached.
# @exitcode 64 More than three arguments were given.
# @exitcode other The status of git pull.
# @example
#   git.pull-rebase main upstream
git.pull-rebase() {
  [[ "$#" -le 3 ]] || { _arg.invalid; return 64; }
  local branch="${1:-}" remote="${2:-origin}" directory="${3:-.}"
  [[ -n "${branch}" ]] || branch="$(git.branch.current "${directory}")" || return "$?"
  _git.require-operands "${remote}" "${branch}" || { _arg.invalid; return 64; }
  _git.run-in-directory "${directory}" pull --rebase "${remote}" "${branch}"
}

# @description Apply one commit, fetching it from a remote only when the repository lacks it.
#
# @arg $1 string Commit to apply.
# @arg $2 string Optional remote to fetch a missing commit from. Defaults to origin.
# @arg $3 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The commit was applied.
# @exitcode 64 The arguments are invalid.
# @exitcode other The status of the git command that failed.
# @example
#   git.cherry-pick 3ce3b61 upstream
git.cherry-pick() {
  [[ "$#" -ge 1 && "$#" -le 3 && -n "$1" ]] || { _arg.invalid; return 64; }
  local revision="$1" remote="${2:-origin}" directory="${3:-.}"
  _git.require-commit "${revision}" "${remote}" "${directory}" || return "$?"
  _git.run-in-directory "${directory}" cherry-pick "${revision}"
}

# @description Continue an in-progress cherry-pick.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The cherry-pick continued.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of git cherry-pick.
# @example
#   git add src/util.sh && git.cherry-pick-continue
git.cherry-pick-continue() { [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${1:-.}" cherry-pick --continue; }

# @description Abort an in-progress cherry-pick.
#
# Untracked files left by the cherry-pick are stashed, or removed when stashing fails.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The cherry-pick was aborted.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of the git command that failed.
# @example
#   git.cherry-pick-abort
git.cherry-pick-abort() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local directory="${1:-.}" path=''
  local untracked=()
  _git.run-in-directory "$directory" cherry-pick --abort || return "$?"
  while IFS= read -r -d '' path; do untracked+=("$path"); done \
    < <(_git.run-in-directory "$directory" ls-files --others --exclude-standard -z)
  [[ "${#untracked[@]}" -gt 0 ]] || return 0
  _git.run-in-directory "$directory" stash push --include-untracked -- "${untracked[@]}" && return 0
  _git.run-in-directory "$directory" clean -fd
}

# @description Push a branch to a remote.
#
# @arg $1 string Optional branch. Defaults to the current branch.
# @arg $2 string Optional remote. Defaults to origin.
# @arg $3 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The branch was pushed.
# @exitcode 1 No branch was given and HEAD is detached.
# @exitcode 64 More than three arguments were given.
# @exitcode other The status of git push.
# @example
#   git.push feature/login
git.push() {
  [[ "$#" -le 3 ]] || { _arg.invalid; return 64; }
  local branch="${1:-}" remote="${2:-origin}" directory="${3:-.}"
  [[ -n "$branch" ]] || branch="$(git.branch.current "$directory")" || return "$?"
  _git.run-in-directory "$directory" push "$remote" "$branch"
}

# @description Push a branch without overwriting a remote update.
#
# @arg $1 string Optional branch. Defaults to the current branch.
# @arg $2 string Optional remote. Defaults to origin.
# @arg $3 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The branch was pushed.
# @exitcode 1 No branch was given and HEAD is detached.
# @exitcode 64 More than three arguments were given.
# @exitcode other The status of git push.
# @example
#   git rebase origin/main && git.push.force-with-lease
git.push.force-with-lease() {
  [[ "$#" -le 3 ]] || { _arg.invalid; return 64; }
  local branch="${1:-}" remote="${2:-origin}" directory="${3:-.}"
  [[ -n "$branch" ]] || branch="$(git.branch.current "$directory")" || return "$?"
  _git.run-in-directory "$directory" push --force-with-lease "$remote" "$branch"
}

# @description Delete a branch on a remote.
#
# @arg $1 string Optional branch to delete. Defaults to the current branch.
# @arg $2 string Optional remote. Defaults to origin.
# @arg $3 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The remote branch was deleted.
# @exitcode 1 No branch was given and HEAD is detached.
# @exitcode 64 More than three arguments were given.
# @exitcode other The status of git push.
# @example
#   git.remote.delete-branch feature/login
git.remote.delete-branch() {
  [[ "$#" -le 3 ]] || { _arg.invalid; return 64; }
  local branch="${1:-}" remote="${2:-origin}" directory="${3:-.}"
  [[ -n "${branch}" ]] || branch="$(git.branch.current "${directory}")" || return "$?"
  _git.require-operands "${remote}" "${branch}" || { _arg.invalid; return 64; }
  _git.run-in-directory "${directory}" push "${remote}" --delete "${branch}"
}

# @description Update all submodules recursively.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 Every submodule was initialized and updated.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of git submodule.
# @example
#   git.submodule.update-all
git.submodule.update-all() { [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${1:-.}" submodule update --init --recursive; }

# @description Discard all changes in a working tree.
#
# The changes, including untracked files, are first saved in a stash, and the branch is reset to the parent of HEAD.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The changes were stashed and the latest commit was removed.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of the git command that failed, including when HEAD has no parent.
# @example
#   git.commit.discard
git.commit.discard() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local directory="${1:-.}"
  _git.run-in-directory "$directory" rev-parse --verify 'HEAD^' >/dev/null || return "$?"
  _git.run-in-directory "$directory" stash push --include-untracked || return "$?"
  _git.run-in-directory "$directory" reset --hard HEAD^
}

# @description Hard reset the current branch to the branch with the same name on a remote.
#
# @arg $1 string Optional remote. Defaults to origin.
# @arg $2 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The branch matches the remote branch.
# @exitcode 1 HEAD is detached.
# @exitcode 64 More than two arguments were given.
# @exitcode other The status of the git command that failed.
# @example
#   git.reset-remote upstream
git.reset-remote() {
  [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }
  local remote="${1:-origin}" directory="${2:-.}" branch=''
  branch="$(git.branch.current "${directory}")" || return "$?"
  _git.require-operands "${remote}" || { _arg.invalid; return 64; }
  _git.run-in-directory "${directory}" fetch "${remote}" || return "$?"
  _git.run-in-directory "${directory}" reset --hard "${remote}/${branch}" --
}

# @description Pull the configured base branch with fast-forward-only semantics.
#
# The base branch is checked out and fast-forwarded from origin, and the original branch is then rebased onto it.
#
# @arg $1 string Optional base branch. Defaults to main.
# @arg $2 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The base branch was updated and the current branch was rebased.
# @exitcode 64 More than two arguments were given.
# @exitcode 65 HEAD is detached.
# @exitcode 75 The base branch could not be fast-forwarded, or the original branch could not be checked out again.
# @exitcode other The status of git checkout or git rebase.
# @example
#   git.pull-base-branch develop
git.pull-base-branch() { [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }; local base="${1:-main}" directory="${2:-.}" current=''; current="$(git.branch.current "$directory")" || return 65; _git.run-in-directory "$directory" checkout "$base" -- || return "$?"; if ! _git.run-in-directory "$directory" pull --ff-only origin "$base"; then _git.run-in-directory "$directory" checkout "$current" -- >/dev/null 2>&1 || true; return 75; fi; _git.run-in-directory "$directory" checkout "$current" -- || return 75; _git.run-in-directory "$directory" rebase "$base"; }

# @description Fetch a remote base branch, switch to the local branch, and rebase it onto the remote one.
#
# @arg $1 string Optional base branch. Defaults to main.
# @arg $2 string Optional remote. Defaults to upstream.
# @arg $3 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The branch was rebased.
# @exitcode 64 More than three arguments were given.
# @exitcode other The status of the git command that failed.
# @example
#   git.rebase-base-branch develop origin
git.rebase-base-branch() {
  [[ "$#" -le 3 ]] || { _arg.invalid; return 64; }
  local branch="${1:-main}" remote="${2:-upstream}" directory="${3:-.}"
  _git.require-operands "${branch}" "${remote}" || { _arg.invalid; return 64; }
  _git.run-in-directory "${directory}" fetch "${remote}" || return "$?"
  _git.run-in-directory "${directory}" checkout "${branch}" -- || return "$?"
  _git.run-in-directory "${directory}" rebase "${remote}/${branch}"
}

# @description Remove $HOME/.git-credentials and the global credential.helper; both may be absent.
#
# @noargs
# @exitcode 0 Neither the file nor the helper remains.
# @exitcode 64 An argument was given.
# @exitcode other The status of git config or rm.
# @example
#   git.credentials.remove
git.credentials.remove() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  if git config --global --get-all credential.helper >/dev/null 2>&1; then
    git config --global --unset-all credential.helper || return "$?"
  fi
  rm -f -- "$HOME/.git-credentials"
}

# @description Make origin fetch every branch in a repository.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The refspec was set.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of git config.
# @example
#   git.config.enable-origin-all-fetch && git.fetch origin
git.config.enable-origin-all-fetch() { [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${1:-.}" config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'; }

# @description Enable pruning on fetch in the global Git configuration.
#
# @noargs
# @exitcode 0 The setting was written.
# @exitcode 64 An argument was given.
# @exitcode other The status of git config.
# @example
#   git.config.enable-prune-fetch
git.config.enable-prune-fetch() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; git config --global fetch.prune true; }

# @description Set the default branch name of new repositories.
#
# @arg $1 string Optional branch name. Defaults to main.
# @exitcode 0 The setting was written.
# @exitcode 64 More than one argument was given or the name is not a valid branch name.
# @exitcode other The status of git config.
# @example
#   git.config.set-default-branch trunk
git.config.set-default-branch() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local branch="${1:-main}"
  git check-ref-format --branch "${branch}" >/dev/null 2>&1 || { _arg.invalid; return 64; }
  git config --global init.defaultBranch "${branch}"
}

# @description Enable rebase on pull in the global Git configuration.
#
# @noargs
# @exitcode 0 The setting was written.
# @exitcode 64 An argument was given.
# @exitcode other The status of git config.
# @example
#   git.config.enable-rebase-on-pull
git.config.enable-rebase-on-pull() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; git config --global pull.rebase true; }

# @description Set the global Git email address.
#
# @arg $1 string Optional email address. Defaults to GIT_EMAIL, then to input from the controlling terminal, where Enter keeps the current address.
# @exitcode 0 The address was set, or an existing one was kept.
# @exitcode 64 More than one argument was given or the value has several lines.
# @exitcode 66 No address is available and none is configured.
# @exitcode 74 The terminal could not be read.
# @exitcode other The status of git config.
# @example
#   git.config.set-email developer@example.com
git.config.set-email() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _git.config.set-identity user.email "${1:-}" GIT_EMAIL 'email address'
}

# @description Read a Git identity value from the controlling terminal, showing the current one.
# @internal
# @arg $1 string What is asked for, such as "user name".
# @arg $2 string The current value, or empty when none is set.
# @stdout The line that was read, which is empty to keep the current value.
_git.read-identity() {
  [[ "$#" -eq 2 ]] || return 64
  local value=''
  if [[ -n "$2" ]]; then
    printf 'Git %s (Enter keeps %s): ' "$1" "$2" >/dev/tty
  else
    printf 'Git %s: ' "$1" >/dev/tty
  fi
  IFS= read -r value </dev/tty || return 74
  printf '%s\n' "${value}"
}

# @description Read a Git identity value from an argument, an environment variable, or the terminal.
#
# The current global value is kept when none of these sources gives one; the
# terminal prompt shows it, and Enter keeps it.
# @internal
_git.config.set-identity() {
  [[ "$#" -eq 4 ]] || return 64
  local key="$1" value="$2" variable="$3" label="$4" current
  [[ -n "${value}" ]] || value="${!variable:-}"
  if [[ -z "${value}" ]] && terminal.is-available; then
    current="$(git config --global --get "${key}" 2>/dev/null)" || current=''
    value="$(_git.read-identity "${label}" "${current}")" || return "$?"
  fi
  if [[ -z "${value}" ]]; then
    git config --global --get "${key}" >/dev/null && return 0
    _console.write-error "Set the Git ${label} with an argument or ${variable}."
    return 66
  fi
  _string.require-one-line "${value}" || return "$?"
  git config --global "${key}" "${value}"
}

# @description Set the global Git user name.
#
# @arg $1 string Optional display name. Defaults to GIT_USERNAME, then to input from the controlling terminal, where Enter keeps the current name.
# @exitcode 0 The name was set, or an existing one was kept.
# @exitcode 64 More than one argument was given or the value has several lines.
# @exitcode 66 No name is available and none is configured.
# @exitcode 74 The terminal could not be read.
# @exitcode other The status of git config.
# @example
#   git.config.set-username 'Alex Example'
git.config.set-username() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _git.config.set-identity user.name "${1:-}" GIT_USERNAME 'user name'
}

# @description Set the global Git HTTP post buffer.
#
# @arg $1 integer Optional buffer size in bytes. Defaults to 524288000 (500 MiB).
# @exitcode 0 The setting was written.
# @exitcode 64 More than one argument was given or the size is not an integer.
# @exitcode other The status of git config.
# @example
#   git.config.set-http-buffer 1048576000
git.config.set-http-buffer() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local size="${1:-524288000}"
  ( [[ "${size}" =~ ^(0|[1-9][0-9]*)$ ]] ) || { _arg.invalid; return 64; }
  git config --global http.postBuffer "${size}"
}

# @description Make Git Credential Manager store credentials with GPG and pass.
#
# The guidance for initializing the pass store is written to standard error.
#
# @noargs
# @stderr How to initialize the pass store.
# @exitcode 0 The setting was written.
# @exitcode 64 An argument was given.
# @exitcode other The status of git config.
# @example
#   git.config.use-gpg-credential-store && security.pass.store.init
git.config.use-gpg-credential-store() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  git config --global credential.credentialStore gpg || return "$?"
  _console.write-error 'Git Credential Manager now stores credentials with pass; initialize it with security.pass.store.init FINGERPRINT.'
}

# @description Use Git Credential Manager as the global credential helper.
#
# Every existing credential.helper value is replaced, because
# git-credential-manager configure adds an empty value and its own path, and
# git config refuses to overwrite several values with one.
#
# @noargs
# @exitcode 0 The setting was written.
# @exitcode 64 An argument was given.
# @exitcode other The status of git config.
# @example
#   git.credential-manager.install && git.config.use-credential-manager
git.config.use-credential-manager() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  git config --global --replace-all credential.helper manager
}

# @description Use the macOS Keychain as the global Git credential helper.
#
# @noargs
# @exitcode 0 The setting was written.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of git config.
# @example
#   git.config.use-osx-keychain
git.config.use-osx-keychain() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; [[ "$(system.operating-system)" == darwin ]] || return 69; git config --global credential.helper osxkeychain; }

# @description Add patterns to the global Git ignore file that every repository uses.
#
# The file is core.excludesfile, also when an included configuration sets it,
# or Git's default ~/.config/git/ignore
# (XDG_CONFIG_HOME/git/ignore) when it is not set. A pattern that is already a
# line of the file is skipped, so running it again changes nothing. A symbolic
# link is kept, and the file it points to gets the patterns.
#
# @arg $@ string Patterns, one line each, such as xcuserdata/.
# @exitcode 0 Every pattern is in the file.
# @exitcode 64 No pattern was given, or a pattern is empty or has a newline.
# @exitcode 69 git is unavailable.
# @exitcode 74 The file could not be created or written.
# @example
#   git.global-ignore.add .DS_Store xcuserdata/ DerivedData/
git.global-ignore.add() {
  [[ "$#" -ge 1 ]] || { _arg.invalid; return 64; }
  local file='' pattern='' text=''
  for pattern in "$@"; do
    [[ -n "${pattern}" && "${pattern}" != *$'\n'* ]] || { _arg.invalid; return 64; }
  done
  shell.command.require git || return "$?"
  # --includes follows [include] files, which --global skips by default, and
  # --path expands ~/ and ~user/ as Git does when it reads the file.
  file="$(git config --global --includes --path --get core.excludesfile 2>/dev/null)" || file=''
  [[ -n "${file}" ]] || file="${XDG_CONFIG_HOME:-${HOME}/.config}/git/ignore"
  # A file kept elsewhere, as in a dotfiles repository, is written through its link.
  if [[ -L "${file}" ]]; then
    shell.command.require readlink || return "$?"
    file="$(readlink -f -- "${file}")" || return 74
  fi
  mkdir -p -- "$(path.directory-name "${file}")" || return 74
  for pattern in "$@"; do
    if [[ -f "${file}" ]] && grep -Fqx -- "${pattern}" "${file}"; then
      continue
    fi
    text="${pattern}"$'\n'
    # A last line without a newline is ended first, so the pattern gets its own line.
    if [[ -s "${file}" && -n "$(tail -c 1 -- "${file}")" ]]; then
      text=$'\n'"${text}"
    fi
    file.append-text "${file}" "${text}" || return "$?"
  done
}

# @description Apply the user identity and the standard global Git settings.
#
# @arg $1 string Optional email address passed to git.config.set-email.
# @arg $2 string Optional display name passed to git.config.set-username.
# @exitcode 0 Every setting was applied.
# @exitcode 64 More than two arguments were given.
# @exitcode other The status of the setting that failed.
# @example
#   git.config.setup developer@example.com 'Alex Example'
git.config.setup() {
  [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }
  git.config.set-email "${1:-}" || return "$?"
  git.config.set-username "${2:-}" || return "$?"
  git.config.set-default-branch main || return "$?"
  git.config.enable-rebase-on-pull || return "$?"
  git.config.enable-prune-fetch
}

# @description List stashes.
#
# @arg $1 string Optional repository directory. Defaults to the current directory.
# @stdout The output of git stash list.
# @exitcode 0 The stashes were written.
# @exitcode 64 More than one argument was given.
# @exitcode other The status of git stash.
# @example
#   git.stash.list
git.stash.list() { [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }; _git.run-in-directory "${1:-.}" stash list; }

# @description Push the current HEAD to a Gerrit review reference.
#
# @arg $1 string Optional target branch of the review. Defaults to the current branch.
# @arg $2 string Optional remote. Defaults to origin.
# @arg $3 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The review was pushed.
# @exitcode 1 No branch was given and HEAD is detached.
# @exitcode 64 More than three arguments were given.
# @exitcode other The status of git push.
# @example
#   git.gerrit.push-review main
git.gerrit.push-review() {
  [[ "$#" -le 3 ]] || { _arg.invalid; return 64; }
  local branch="${1:-}" remote="${2:-origin}" directory="${3:-.}"
  [[ -n "${branch}" ]] || branch="$(git.branch.current "${directory}")" || return "$?"
  _git.require-operands "${remote}" "${branch}" || { _arg.invalid; return 64; }
  _git.run-in-directory "${directory}" push "${remote}" "HEAD:refs/for/${branch}"
}

# @description Push the current HEAD to a Gerrit review reference as work in progress.
#
# @arg $1 string Optional target branch of the review. Defaults to the current branch.
# @arg $2 string Optional remote. Defaults to origin.
# @arg $3 string Optional repository directory. Defaults to the current directory.
# @exitcode 0 The review was pushed.
# @exitcode 1 No branch was given and HEAD is detached.
# @exitcode 64 More than three arguments were given.
# @exitcode other The status of git push.
# @example
#   git.gerrit.push-review-wip main
git.gerrit.push-review-wip() {
  [[ "$#" -le 3 ]] || { _arg.invalid; return 64; }
  local branch="${1:-}" remote="${2:-origin}" directory="${3:-.}"
  [[ -n "${branch}" ]] || branch="$(git.branch.current "${directory}")" || return "$?"
  _git.require-operands "${remote}" "${branch}" || { _arg.invalid; return 64; }
  _git.run-in-directory "${directory}" push "${remote}" "HEAD:refs/for/${branch}%wip"
}

# @description Install Sourcetree with Homebrew on macOS.
#
# The sourcetree cask installs the application into /Applications, and
# Sourcetree updates itself afterward.
#
# @arg $1 string Optional Sourcetree version; only the current Homebrew version is accepted.
# @exitcode 0 Sourcetree is installed.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The system is not macOS, or the version is not the current one.
# @exitcode other The status of brew.
# @example
#   git.sourcetree.install
git.sourcetree.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask sourcetree "${1:-}"
}

# @description Write the installed Git Credential Manager version.
#
# @noargs
# @stdout The installed version.
# @exitcode 0 The version was written.
# @exitcode 64 An argument was given.
# @exitcode 69 git-credential-manager is unavailable.
# @exitcode other The status of git-credential-manager.
# @example
#   git.credential-manager.version.list
git.credential-manager.version.list() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; _docker.run-command git-credential-manager --version; }

# @description Write the release asset names that may hold one Git Credential Manager version.
#
# Releases before 2.7 name the Linux x64 archive gcm-linux_amd64.VERSION.tar.gz.
# @internal
_git.credential-manager.asset-names() {
  [[ "$#" -eq 3 ]] || return 64
  printf 'gcm-%s-%s-%s.tar.gz\n' "$1" "$2" "$3"
  [[ "$1" != linux || "$2" != x64 ]] || printf 'gcm-linux_amd64.%s.tar.gz\n' "$3"
}

# @description Download one Git Credential Manager version and keep it when it starts on this system.
# @internal
# @arg $1 string PLATFORM osx or linux.
# @arg $2 string ARCHITECTURE x64 or arm64.
# @arg $3 string VERSION Release version.
_git.credential-manager.install-version() {
  [[ "$#" -eq 3 ]] || return 64
  local version="$3" destination='' temporary='' asset='' downloaded=0 actual_version=''
  destination="${HOME}/.local/lib/git-credential-manager/${version}"
  [[ ! -x "${destination}/git-credential-manager" ]] || return 0
  temporary="$(_package.temporary-directory)" || return "$?"
  while IFS= read -r asset; do
    if _package.download \
      "https://github.com/git-ecosystem/git-credential-manager/releases/download/v${version}/${asset}" \
      "${temporary}/gcm.tar.gz" 2>/dev/null; then
      downloaded=1
      break
    fi
  done < <(_git.credential-manager.asset-names "$1" "$2" "${version}")
  if [[ "${downloaded}" -eq 0 ]]; then
    rm -rf -- "${temporary}"
    return 69
  fi
  mkdir -p -- "${temporary}/unpacked" || { rm -rf -- "${temporary}"; return 74; }
  tar -xzf "${temporary}/gcm.tar.gz" -C "${temporary}/unpacked" || { rm -rf -- "${temporary}"; return 74; }
  # A build for a newer C library fails here, before anything is installed.
  actual_version="$("${temporary}/unpacked/git-credential-manager" --version 2>/dev/null)" ||
    { rm -rf -- "${temporary}"; return 69; }
  [[ "${actual_version}" == "${version}" || "${actual_version}" == "${version}"+* ]] ||
    { rm -rf -- "${temporary}"; return 69; }
  mkdir -p -- "${HOME}/.local/lib/git-credential-manager" || { rm -rf -- "${temporary}"; return 74; }
  # A directory left by an interrupted installation is replaced, because mv
  # would otherwise move the new tree inside it.
  if [[ -e "${destination}" || -L "${destination}" ]]; then
    rm -rf -- "${destination}" || { rm -rf -- "${temporary}"; return 74; }
  fi
  mv -- "${temporary}/unpacked" "${destination}" || { rm -rf -- "${temporary}"; return 74; }
  rm -rf -- "${temporary}"
}

# @description Install the ICU library that Git Credential Manager, a .NET program, needs on Linux.
# @internal
_git.credential-manager.install-icu() {
  [[ "$#" -eq 0 ]] || return 64
  local platform='' name=''
  if command -v ldconfig >/dev/null 2>&1 && ldconfig -p 2>/dev/null | grep -q 'libicuuc\.so'; then
    return 0
  fi
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    ubuntu)
      _package.refresh || return "$?"
      # The package name carries the ICU major version, such as libicu60 on Ubuntu 18.04.
      name="$(apt-cache pkgnames libicu 2>/dev/null | grep -E '^libicu[0-9]+$' | sort -V | tail -n 1)"
      [[ -n "${name}" ]] || return 69
      _package.install "${name}"
      ;;
    fedora)
      _package.install libicu
      ;;
  esac
}

# @description Install an official Git Credential Manager release for this OS and CPU.
#
# Each release is built for a minimum C library: 3.0 needs glibc 2.34, so
# Ubuntu 18.04 and 20.04 run 2.9. On Linux the ICU library is installed
# first, because the program does not start without it. Without VERSION, releases are tried from
# the newest until one starts on this system. A requested VERSION that does
# not start returns 69 without installing anything.
#
# @arg $1 string Optional major.minor.patch release. Defaults to the newest release that starts.
# @stderr A message when no release starts on this system.
# @exitcode 0 Git Credential Manager was installed.
# @exitcode 64 More than one argument was given or the version is malformed.
# @exitcode 69 The platform or CPU is unsupported, or no release starts.
# @exitcode 74 A download or file operation failed.
# @exitcode other The status of the step that failed.
# @example
#   git.credential-manager.install-package 2.6.1
git.credential-manager.install-package() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local version="${1:-}" platform='' architecture='' candidates='' candidate='' status=69
  ( [[ -z "${version}" || "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin) platform='osx' ;;
    ubuntu | fedora) platform='linux' ;;
  esac
  architecture="$(uname -m)" || return 74
  case "${architecture}" in
    x86_64 | amd64) architecture='x64' ;;
    aarch64 | arm64) architecture='arm64' ;;
    *) return 69 ;;
  esac
  if [[ "${platform}" == linux ]]; then
    _git.credential-manager.install-icu || return "$?"
  fi
  if [[ -n "${version}" ]]; then
    _git.credential-manager.install-version "${platform}" "${architecture}" "${version}" || return "$?"
  else
    candidates="$(_package.github-release-versions git-ecosystem/git-credential-manager)" || return "$?"
    while IFS= read -r candidate; do
      [[ -n "${candidate}" ]] || continue
      status=0
      _git.credential-manager.install-version "${platform}" "${architecture}" "${candidate}" || status="$?"
      [[ "${status}" -eq 69 ]] || break
    done < <(printf '%s\n' "${candidates}" | sed '1!G;h;$!d')
    if [[ "${status}" -ne 0 ]]; then
      [[ "${status}" -ne 69 ]] || _console.write-error 'No Git Credential Manager release starts on this system.'
      return "${status}"
    fi
    version="${candidate}"
  fi
  dir.ensure-exists "${HOME}/.local/bin" || return 74
  ln -sfn -- "${HOME}/.local/lib/git-credential-manager/${version}/git-credential-manager" \
    "${HOME}/.local/bin/git-credential-manager" || return 74
}

# @description Install Git from the system package on Ubuntu and Fedora.
#
# @arg $1 string Optional package version. Defaults to the package manager's current version.
# @exitcode 0 Git is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   git.install
git.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.require-platform ubuntu fedora || return "$?"
  _package.install-version git "${1:-}"
}

# @description Run the Git Credential Manager configuration command.
#
# @noargs
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   git.credential-manager.configure
git.credential-manager.configure() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local command="${HOME}/.local/bin/git-credential-manager"
  if [[ ! -x "${command}" ]]; then
    command="$(command -v git-credential-manager)" || return 69
  fi
  "${command}" configure
}

# @description Install Git Credential Manager, register its path, and configure it.
#
# @arg $1 string Optional release version.
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   git.credential-manager.install
git.credential-manager.install() {
  git.credential-manager.install-package "$@" || return "$?"
  env.add-path "${HOME}/.local/bin" || return "$?"
  git.credential-manager.configure
}
