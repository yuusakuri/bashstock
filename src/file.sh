#!/usr/bin/env bash
# @file file
# @brief Reading, writing, finding, and replacing text in files.
# @description Text is written to a temporary file in the target directory and then moved into place.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2234,SC2317,SC2319,SC2329

# @description Require a readable regular file that is not a symbolic link.
# @internal
_file.require-existing() {
  if [[ "$#" -ne 1 || -z "$1" ]]; then
    return 64
  fi
  if [[ -L "$1" || ! -f "$1" || ! -r "$1" ]]; then
    return 66
  fi
}

# @description Require an existing regular file without checking read permissions.
# @internal
_file.require-regular-target() {
  if [[ "$#" -ne 1 || -z "$1" ]]; then
    return 64
  fi
  if [[ -L "$1" || ! -f "$1" ]]; then
    return 66
  fi
}

# @description Require a text file without NUL bytes.
# @internal
_file.require-no-nul() {
  if [[ "$#" -ne 1 ]]; then
    return 64
  fi

  local chunk=''
  local status=''
  while :; do
    chunk=''
    IFS= read -r -n 8192 -d '' chunk <&3
    status="$?"
    if [[ "${status}" -ne 0 ]]; then
      return 0
    fi
    if [[ "${#chunk}" -lt 8192 ]]; then
      return 64
    fi
  done 3<"$1"
}

# @description Create an empty regular file when it does not exist.
#
# The mode applies only to a newly created file and is independent of the
# caller's umask. An existing regular file is left unchanged.
#
# @arg $1 string File path.
# @arg $2 string Optional octal mode for a new file. Defaults to 0644.
# @exitcode 0 The file exists or was created.
# @exitcode 64 The path is empty, the mode is invalid, or the argument count is wrong.
# @exitcode 66 The path is not a regular file.
# @exitcode 74 The file could not be created with the requested mode.
# @example
#   file.ensure-exists "${HOME}/.env" 0600
file.ensure-exists() {
  [[ "$#" -ge 1 && "$#" -le 2 ]] || { _arg.invalid; return 64; }
  [[ -n "$1" ]] || { _arg.invalid; return 64; }
  ( [[ "${2:-0644}" =~ ^0[0-7]{3}$ ]] ) || { _arg.invalid; return 64; }
  if [[ ! -e "$1" ]]; then
    (umask 077 && : >>"$1") && chmod "${2:-0644}" "$1" || return 74
  fi
  [[ -f "$1" ]] || return 66
}

# @description Require a one-line expression that compiles as a Python regular expression.
# @internal
_file.require-python-expression() {
  if [[ "$#" -ne 1 ]] || ! _string.require-one-line "$1"; then
    return 64
  fi
  python.run -c 'import re, sys; re.compile(sys.argv[1])' "$1" 2>/dev/null || {
    local status="$?"
    [[ "$status" -eq 69 ]] && return 69
    return 64
  }
}

# @description Require a one-line expression that compiles as a Bash extended regular expression.
# @internal
_file.require-bash-expression() {
  if [[ "$#" -ne 2 ]] ||
    [[ -z "$1" ]] ||
    ! _string.require-one-line "$1" ||
    ! ( [[ "$2" -eq 0 || "$2" -eq 1 ]] ); then
    return 64
  fi

  if ! (
    local status=''
    ( [[ '' =~ $1 ]] ) 2>/dev/null
    status="$?"
    if [[ "${status}" -eq 2 ]]; then
      return 1
    fi
    if [[ "$2" -eq 1 && "${status}" -eq 0 ]]; then
      return 1
    fi
  ); then
    return 64
  fi
}

# @description Copy file content and metadata to another path.
# @internal
_file.copy-metadata-and-content() {
  if [[ "$#" -ne 2 ]]; then
    return 64
  fi

  case "$(system.operating-system)" in
    darwin)
      cp -p "$1" "$2" >/dev/null 2>&1
      ;;
    linux)
      cp --preserve=all "$1" "$2" >/dev/null 2>&1
      ;;
    *)
      return 69
      ;;
  esac
}

# @description Create a temporary path beside the target file.
# @internal
_file.temporary-path() {
  if [[ "$#" -ne 1 ]]; then
    return 64
  fi

  local directory=''
  local name=''
  directory="$(path.directory-name "$1")" || return "$?"
  name="$(path.base-name "$1")" || return "$?"
  command -v mktemp >/dev/null 2>&1 || return 69
  mktemp "${directory}/.${name}.bashstock.XXXXXX" 2>/dev/null || return 74
}

# @description Test whether the effective user can update a file atomically.
# @internal
_file.can-update() {
  if [[ "$#" -ne 1 || -z "$1" || -L "$1" ]]; then
    return 1
  fi

  local directory=''
  directory="$(path.directory-name "$1")" || return 1
  if [[ -e "$1" ]]; then
    [[ -f "$1" && -r "$1" && -w "$1" &&
      -d "${directory}" && -w "${directory}" && -x "${directory}" ]]
    return
  fi
  [[ -d "${directory}" && -w "${directory}" && -x "${directory}" ]]
}

# @description Test whether the effective user can append to a file.
# @internal
_file.can-append() {
  if [[ "$#" -ne 1 || -z "$1" || -L "$1" ]]; then
    return 1
  fi

  if [[ -e "$1" ]]; then
    [[ -f "$1" && -w "$1" ]]
    return
  fi

  local directory=''
  directory="$(path.directory-name "$1")" || return 1
  [[ -d "${directory}" && -w "${directory}" && -x "${directory}" ]]
}

# @description Test whether appending requires administrator permissions.
# @internal
_file.requires-root-to-append() {
  if [[ "$#" -ne 1 ]]; then
    return 64
  fi
  if [[ "${EUID}" -eq 0 ]]; then
    return 1
  fi
  ! _file.can-append "$1"
}

# @description Test whether any target requires administrator permissions to update.
# @internal
_file.requires-root() {
  if [[ "$#" -lt 1 ]]; then
    return 64
  fi
  if [[ "${EUID}" -eq 0 ]]; then
    return 1
  fi

  local path=''
  for path in "$@"; do
    if ! _file.can-update "${path}"; then
      return 0
    fi
  done
  return 1
}

# @description Replace regular-expression matches in one line using Bash.
# @internal
_file.replace-line() {
  if [[ "$#" -ne 4 ]]; then
    return 64
  fi

  local value="$1"
  local expression="$2"
  local replacement="$3"
  local replace_all="$4"
  local result=''
  local pattern=''
  local match=''
  local length="${#value}"
  local cursor='0'
  local index=''
  local match_start=''
  local match_length=''
  local found='0'
  local matched='0'

  if ! [[ "${value}" =~ ${expression} ]]; then
    FILE_REPLACED_LINE="${value}"
    return 1
  fi
  while [[ "${cursor}" -le "${length}" ]]; do
    found='0'
    for ((index = cursor; index <= length; index++)); do
      pattern="^(.{${index}})(${expression})"
      if [[ "${value}" =~ ${pattern} ]]; then
        match="${BASH_REMATCH[2]}"
        match_start="${#BASH_REMATCH[1]}"
        match_length="${#match}"
        found='1'
        break
      fi
    done

    if [[ "${found}" -eq 0 ]]; then
      result="${result}${value:cursor}"
      break
    fi

    matched='1'
    result="${result}${value:cursor:match_start-cursor}${replacement}"
    cursor=$((match_start + match_length))

    if [[ "${replace_all}" -eq 0 ]]; then
      result="${result}${value:cursor}"
      break
    fi

    if [[ "${match_length}" -eq 0 ]]; then
      if [[ "${cursor}" -ge "${length}" ]]; then
        break
      fi
      result="${result}${value:cursor:1}"
      cursor=$((cursor + 1))
    fi
  done

  FILE_REPLACED_LINE="${result}"
  [[ "${matched}" -eq 1 ]]
}

# @description Prepare a metadata-preserving replacement file.
# @internal
_file.prepare-replacement() {
  if [[ "$#" -ne 5 ]]; then
    return 64
  fi

  local source="$1"
  local expression="$2"
  local replacement="$3"
  local append_when_missing="$4"
  local replace_all="$5"
  local temporary=''
  local line=''
  local replaced=''
  local read_status=''
  local changed='0'
  local saw_bytes='0'
  local ended_with_newline='0'
  local FILE_REPLACED_LINE=''
  local status=''

  shopt -u nocasematch
  temporary="$(_file.temporary-path "${source}")" || return "$?"
  if ! _file.copy-metadata-and-content "${source}" "${temporary}"; then
    rm -f -- "${temporary}"
    return 74
  fi

  : >"${temporary}" || {
    rm -f -- "${temporary}"
    return 74
  }

  while :; do
    line=''
    IFS= read -r line <&3
    read_status="$?"
    if [[ "${read_status}" -ne 0 && -z "${line}" ]]; then
      break
    fi

    saw_bytes='1'
    if _file.replace-line \
      "${line}" "${expression}" "${replacement}" "${replace_all}"; then
      replaced="${FILE_REPLACED_LINE}"
      changed='1'
    else
      status="$?"
      if [[ "${status}" -ne 1 ]]; then
        rm -f -- "${temporary}"
        return "${status}"
      fi
      replaced="${FILE_REPLACED_LINE}"
    fi

    if [[ "${read_status}" -eq 0 ]]; then
      printf '%s\n' "${replaced}" >>"${temporary}" || {
        rm -f -- "${temporary}"
        return 74
      }
      ended_with_newline='1'
    else
      printf '%s' "${replaced}" >>"${temporary}" || {
        rm -f -- "${temporary}"
        return 74
      }
      ended_with_newline='0'
      break
    fi
  done 3<"${source}"

  if [[ "${changed}" -eq 0 && "${append_when_missing}" -eq 1 ]]; then
    if [[ "${saw_bytes}" -eq 1 && "${ended_with_newline}" -eq 0 ]]; then
      printf '\n' >>"${temporary}" || {
        rm -f -- "${temporary}"
        return 74
      }
    fi
    printf '%s\n' "${replacement}" >>"${temporary}" || {
      rm -f -- "${temporary}"
      return 74
    }
    changed='1'
  fi

  if [[ "${changed}" -eq 1 ]]; then
    printf '%s\n' "${temporary}"
    return 0
  fi

  rm -f -- "${temporary}"
  return 1
}

# @description Test whether any file line matches a Python regular expression.
#
# @arg $1 string Readable regular file; a symbolic link is refused.
# @arg $2 string Python regular expression without newlines.
# @exitcode 0 At least one line matches.
# @exitcode 1 No line matches.
# @exitcode 64 The expression is invalid, or the argument count is not two.
# @exitcode 66 The file is missing, unreadable, or a symbolic link.
# @exitcode 69 Python 3 is unavailable.
# @example
#   file.contains-match /etc/hosts '^127\.0\.0\.1\s+localhost\b'
file.contains-match() {
  if [[ "$#" -ne 2 ]]; then
    _arg.invalid
    return 64
  fi
  _file.require-existing "$1" || return "$?"
  _file.require-python-expression "$2" || return "$?"

  python.run -c '
import re
import sys
path, expression = sys.argv[1:]
try:
    pattern = re.compile(expression)
except re.error:
    sys.exit(64)
try:
    with open(path, encoding="utf-8", errors="surrogateescape") as stream:
        for line in stream:
            if pattern.search(line):
                sys.exit(0)
except OSError:
    sys.exit(66)
sys.exit(1)
' "$1" "$2" 2>/dev/null
}

# @description Replace Python regular-expression matches on each file line, with group references.
#
# Every match on every line is replaced. The replacement follows Python's
# re.sub: \1 and \g<name> insert a group, and \n inserts a newline. Each line
# is matched without its line ending, LF, CRLF, or CR, which is kept. The file
# is rewritten through a temporary file only when a line matched, and root is
# used only when the current user cannot write it.
#
# @arg $1 string Regular text file to update; a symbolic link is refused.
# @arg $2 string Python regular expression without newlines.
# @arg $3 string One-line Python replacement template.
# @exitcode 0 At least one match was replaced.
# @exitcode 1 No line matched, so the file is unchanged.
# @exitcode 64 The expression or replacement is invalid, the file contains NUL bytes, or the argument count is not three.
# @exitcode 66 The file is missing, unreadable, not a regular file, or a symbolic link.
# @exitcode 69 Python 3 is unavailable.
# @exitcode 74 The file could not be rewritten.
# @exitcode other The status of the root helper when elevation was needed.
# @example
#   file.replace-matches app.desktop '^(Exec=\S+)(.*)$' '\1 --verbose\2'
file.replace-matches() {
  if [[ "$#" -ne 3 ]] || ! _string.require-one-line "$3"; then
    _arg.invalid
    return 64
  fi
  _file.require-regular-target "$1" || return "$?"
  _file.require-python-expression "$2" || return "$?"
  if _file.requires-root "$1"; then
    _bashstock.run-as-root replace-matches "$@"
    return
  fi
  _file.require-existing "$1" || return "$?"
  _file.require-no-nul "$1" || return "$?"

  local temporary='' status=0
  temporary="$(_file.temporary-path "$1")" || return "$?"
  if ! _file.copy-metadata-and-content "$1" "${temporary}"; then
    rm -f -- "${temporary}"
    return 74
  fi
  python.run -c '
import re
import sys
path, temporary, expression, replacement = sys.argv[1:]
try:
    pattern = re.compile(expression)
except re.error:
    sys.exit(64)
count = 0
lines = []
try:
    with open(path, encoding="utf-8", errors="surrogateescape", newline="") as stream:
        for line in stream:
            if line.endswith("\r\n"):
                ending = "\r\n"
            elif line.endswith(("\n", "\r")):
                ending = line[-1]
            else:
                ending = ""
            try:
                line, replaced = pattern.subn(replacement, line[:len(line) - len(ending)])
            except (re.error, IndexError):
                sys.exit(64)
            count += replaced
            lines.append(line + ending)
except OSError:
    sys.exit(66)
if count == 0:
    sys.exit(1)
try:
    with open(temporary, "w", encoding="utf-8", errors="surrogateescape", newline="") as stream:
        stream.write("".join(lines))
except OSError:
    sys.exit(74)
' "$1" "${temporary}" "$2" "$3" 2>/dev/null || status="$?"
  if [[ "${status}" -ne 0 ]]; then
    rm -f -- "${temporary}"
    return "${status}"
  fi
  if ! mv -f -- "${temporary}" "$1" 2>/dev/null; then
    rm -f -- "${temporary}"
    return 74
  fi
}

# @description Test a file against an expected SHA-256 digest.
#
# sha256sum is used on Linux and shasum on macOS; the digest is compared without regard to case.
#
# @arg $1 string Readable regular file.
# @arg $2 string Expected digest as 64 hexadecimal digits.
# @exitcode 0 The digest matches.
# @exitcode 1 The digest differs.
# @exitcode 64 The digest is not 64 hexadecimal digits, or the argument count is not two.
# @exitcode 66 The file is missing, unreadable, or a symbolic link.
# @exitcode 69 sha256sum or shasum is unavailable.
# @exitcode 74 The digest could not be computed.
# @example
#   file.verify-sha256 node.tar.gz "${expected_sha256}" || rm -f node.tar.gz
file.verify-sha256() {
  if [[ "$#" -ne 2 ]]; then
    _arg.invalid
    return 64
  fi
  _file.require-existing "$1" || return "$?"
  if ! ( [[ "$2" =~ ^[0-9A-Fa-f]{64}$ ]] ); then
    _arg.invalid
    return 64
  fi

  local output=''
  local actual=''
  case "$(system.operating-system)" in
    darwin)
      command -v shasum >/dev/null 2>&1 || return 69
      output="$(shasum -a 256 -- "$1" 2>/dev/null)" || return 74
      ;;
    linux)
      command -v sha256sum >/dev/null 2>&1 || return 69
      output="$(sha256sum -- "$1" 2>/dev/null)" || return 74
      ;;
    *)
      return 69
      ;;
  esac
  actual="${output%% *}"
  [[ "$(string.lower "${actual}")" == "$(string.lower "$2")" ]]
}

# @description Append text without conversion, elevating only when permissions require it.
#
# The text is written exactly, so include a trailing newline when one is needed.
# A missing file is created with mode 0644 whatever the caller's umask is.
#
# @arg $1 string File path; a symbolic link is refused.
# @arg $2 string Text to append.
# @exitcode 0 The text was appended.
# @exitcode 64 The path is empty or a symbolic link, or the argument count is not two.
# @exitcode 66 The path exists but is not a regular file.
# @exitcode 74 The file could not be written.
# @exitcode other The status of the root helper when elevation was needed.
# @example
#   file.append-text "${HOME}/.bashrc" $'export EDITOR=vim\n'
file.append-text() {
  if [[ "$#" -ne 2 || -z "$1" || -L "$1" ]]; then
    _arg.invalid
    return 64
  fi
  if [[ -e "$1" && ! -f "$1" ]]; then
    return 66
  fi

  if _file.requires-root-to-append "$1"; then
    _bashstock.run-as-root append-text "$1" "$2"
    return
  fi
  if [[ ! -e "$1" ]]; then
    # >> never truncates text that a concurrent caller appended after the check.
    (umask 077 && : >>"$1") 2>/dev/null && chmod 0644 "$1" || return 74
  fi
  printf '%s' "$2" >>"$1" 2>/dev/null || return 74
}

# @description Replace Bash extended-regular-expression matches on every file line.
# @internal
_file.replace-text() {
  if [[ "$#" -ne 4 ]] ||
    ! ( [[ "$4" -eq 0 || "$4" -eq 1 ]] ) ||
    ! _string.require-one-line "$2" ||
    ! _string.require-one-line "$3"; then
    return 64
  fi

  local file="$1"
  local replace_all="$4"
  local temporary=''
  _file.require-existing "${file}" || return "$?"
  _file.require-no-nul "${file}" || return "$?"
  _file.require-bash-expression "$2" "${replace_all}" || return "$?"

  temporary="$(_file.prepare-replacement \
    "${file}" "$2" "$3" 0 "${replace_all}")" || return "$?"
  if ! mv -f -- "${temporary}" "${file}" 2>/dev/null; then
    rm -f -- "${temporary}"
    return 74
  fi
}

# @description Replace the first Bash ERE match on every file line.
#
# The file is rewritten through a temporary file, and root is used only when
# the current user cannot write it.
#
# @arg $1 string Regular text file to update.
# @arg $2 string Nonempty Bash extended regular expression without newlines.
# @arg $3 string Literal one-line replacement text.
# @exitcode 0 The file was processed, whether or not a line matched.
# @exitcode 64 The expression or replacement is invalid, or the argument count is not three.
# @exitcode 66 The file is missing, not a regular file, or a symbolic link.
# @exitcode 74 The file could not be rewritten.
# @exitcode other The status of the root helper when elevation was needed.
# @example
#   file.replace-text /etc/ssh/sshd_config '^#?PasswordAuthentication .*$' 'PasswordAuthentication no'
file.replace-text() {
  if [[ "$#" -ne 3 ]]; then
    _arg.invalid
    return 64
  fi
  _file.require-regular-target "$1" || return "$?"
  _file.require-bash-expression "$2" 0 || return "$?"
  _string.require-one-line "$3" || return "$?"
  if _file.requires-root "$1"; then
    _bashstock.run-as-root replace-text "$@"
    return
  fi
  _file.replace-text "$@" 0
}

# @description Replace every nonempty Bash ERE match on every file line.
#
# @arg $1 string Regular text file to update.
# @arg $2 string Bash extended regular expression that cannot match an empty string.
# @arg $3 string Literal one-line replacement text.
# @exitcode 0 The file was processed, whether or not a line matched.
# @exitcode 64 The expression can match an empty string or is invalid, or the argument count is not three.
# @exitcode 66 The file is missing, not a regular file, or a symbolic link.
# @exitcode 74 The file could not be rewritten.
# @exitcode other The status of the root helper when elevation was needed.
# @example
#   file.replace-all-text settings.ini 'http://' 'https://'
file.replace-all-text() {
  if [[ "$#" -ne 3 ]]; then
    _arg.invalid
    return 64
  fi
  _file.require-regular-target "$1" || return "$?"
  _file.require-bash-expression "$2" 1 || return "$?"
  _string.require-one-line "$3" || return "$?"
  if _file.requires-root "$1"; then
    _bashstock.run-as-root replace-all-text "$@"
    return
  fi
  _file.replace-text "$@" 1
}

# @description Replace line matches across files with rollback on failure.
# @internal
_file.replace-text-in-files() {
  if [[ "$#" -lt 4 ]] ||
    ! ( [[ "$1" -eq 0 || "$1" -eq 1 ]] ); then
    return 64
  fi

  local replace_all="$1"
  local expression="$2"
  local replacement="$3"
  local paths=()
  local prepared=()
  local backups=()
  local path=''
  local temporary=''
  local backup=''
  local status=''
  local index=''
  local restore_status='0'
  shift 3
  paths=("$@")

  if ! _string.require-one-line "${expression}" ||
    ! _string.require-one-line "${replacement}"; then
    return 64
  fi
  _file.require-bash-expression \
    "${expression}" "${replace_all}" || return "$?"
  for path in "${paths[@]}"; do
    _file.require-existing "${path}" || return "$?"
    _file.require-no-nul "${path}" || return "$?"
  done

  for path in "${paths[@]}"; do
    backup="$(_file.temporary-path "${path}")" || {
      status="$?"
      break
    }
    if ! _file.copy-metadata-and-content "${path}" "${backup}"; then
      rm -f -- "${backup}"
      status='74'
      break
    fi
    backups[${#backups[@]}]="${backup}"

    temporary="$(_file.prepare-replacement \
      "${path}" "${expression}" "${replacement}" 0 "${replace_all}")" || {
      status="$?"
      break
    }
    prepared[${#prepared[@]}]="${temporary}"
  done

  if [[ -n "${status}" ]]; then
    for temporary in "${prepared[@]}" "${backups[@]}"; do
      [[ -n "${temporary}" ]] && rm -f -- "${temporary}"
    done
    return "${status}"
  fi

  for ((index = 0; index < ${#paths[@]}; index++)); do
    if ! mv -f -- "${prepared[index]}" "${paths[index]}" 2>/dev/null; then
      status='74'
      break
    fi
  done

  if [[ -n "${status}" ]]; then
    for ((index = 0; index < ${#backups[@]}; index++)); do
      if ! mv -f -- "${backups[index]}" "${paths[index]}" 2>/dev/null; then
        restore_status='74'
      fi
    done
    for temporary in "${prepared[@]}" "${backups[@]}"; do
      [[ -n "${temporary}" ]] && rm -f -- "${temporary}"
    done
    [[ "${restore_status}" -eq 0 ]] || return 74
    return "${status}"
  fi

  for backup in "${backups[@]}"; do
    rm -f -- "${backup}"
  done
}

# @description Replace line matches across multiple files.
#
# Every file is checked before any is changed, and root is used only when one
# of them cannot be written by the current user.
#
# @arg $1 string Nonempty Bash extended regular expression without newlines.
# @arg $2 string Literal one-line replacement text.
# @arg $@ string Regular text files to update; at least one.
# @exitcode 0 The files were processed.
# @exitcode 64 The expression or replacement is invalid, or fewer than three arguments were given.
# @exitcode 66 A file is missing, not a regular file, or a symbolic link.
# @exitcode 74 A file could not be rewritten.
# @exitcode other The status of the root helper when elevation was needed.
# @example
#   file.replace-text-in-files '^version=.*$' 'version=2.0.0' app/a.properties app/b.properties
file.replace-text-in-files() {
  if [[ "$#" -lt 3 ]]; then
    _arg.invalid
    return 64
  fi
  local paths=("${@:3}")
  local path=''
  _file.require-bash-expression "$1" 0 || return "$?"
  _string.require-one-line "$2" || return "$?"
  for path in "${paths[@]}"; do
    _file.require-regular-target "${path}" || return "$?"
  done
  if _file.requires-root "${paths[@]}"; then
    _bashstock.run-as-root replace-text-in-files "$@"
    return
  fi
  _file.replace-text-in-files 0 "$@"
}

# @description Replace every line match across multiple files.
#
# @arg $1 string Bash extended regular expression that cannot match an empty string.
# @arg $2 string Literal one-line replacement text.
# @arg $@ string Regular text files to update; at least one.
# @exitcode 0 The files were processed.
# @exitcode 64 The expression or replacement is invalid, or fewer than three arguments were given.
# @exitcode 66 A file is missing, not a regular file, or a symbolic link.
# @exitcode 74 A file could not be rewritten.
# @exitcode other The status of the root helper when elevation was needed.
# @example
#   file.replace-all-text-in-files 'example\.org' 'example.com' docs/*.md
file.replace-all-text-in-files() {
  if [[ "$#" -lt 3 ]]; then
    _arg.invalid
    return 64
  fi
  local paths=("${@:3}")
  local path=''
  _file.require-bash-expression "$1" 1 || return "$?"
  _string.require-one-line "$2" || return "$?"
  for path in "${paths[@]}"; do
    _file.require-regular-target "${path}" || return "$?"
  done
  if _file.requires-root "${paths[@]}"; then
    _bashstock.run-as-root replace-all-text-in-files "$@"
    return
  fi
  _file.replace-text-in-files 1 "$@"
}

# @description Replace line matches or append one line when no match exists.
# @internal
_file.replace-text-or-append() {
  if [[ "$#" -ne 4 ]] ||
    ! ( [[ "$4" -eq 0 || "$4" -eq 1 ]] ) ||
    ! _string.require-one-line "$2" ||
    ! _string.require-one-line "$3"; then
    return 64
  fi
  local replace_all="$4"
  _file.require-existing "$1" || return "$?"
  _file.require-no-nul "$1" || return "$?"
  _file.require-bash-expression "$2" "${replace_all}" || return "$?"

  local temporary=''
  temporary="$(_file.prepare-replacement \
    "$1" "$2" "$3" 1 "${replace_all}")" || return "$?"
  if ! mv -f -- "${temporary}" "$1" 2>/dev/null; then
    rm -f -- "${temporary}"
    return 74
  fi
}

# @description Replace every line match or append one line when no match exists.
#
# Only the matched text is replaced, so anchor the expression with ^ and $ to
# replace a whole line.
#
# @arg $1 string Regular text file to update.
# @arg $2 string Bash extended regular expression that cannot match an empty string.
# @arg $3 string Literal one-line text used as the replacement and as the appended line.
# @exitcode 0 The file was updated.
# @exitcode 64 The expression or text is invalid, or the argument count is not three.
# @exitcode 66 The file is missing, not a regular file, or a symbolic link.
# @exitcode 74 The file could not be rewritten.
# @exitcode other The status of the root helper when elevation was needed.
# @example
#   file.replace-text-or-append "${HOME}/.zshrc" '^export EDITOR=.*$' 'export EDITOR=vim'
file.replace-text-or-append() {
  if [[ "$#" -ne 3 ]]; then
    _arg.invalid
    return 64
  fi
  _file.require-regular-target "$1" || return "$?"
  _file.require-bash-expression "$2" 1 || return "$?"
  _string.require-one-line "$3" || return "$?"
  if _file.requires-root "$1"; then
    _bashstock.run-as-root replace-or-append-text "$@"
    return
  fi
  _file.replace-text-or-append "$@" 1
}

# @description Replace matching text or append it using the established API name.
#
# Same as file.replace-text-or-append.
#
# @arg $1 string Regular text file to update.
# @arg $2 string Bash extended regular expression that cannot match an empty string.
# @arg $3 string Literal one-line text.
# @exitcode 0 The file was updated.
# @exitcode 64 An argument is invalid.
# @exitcode 66 The file is missing, not a regular file, or a symbolic link.
# @exitcode 74 The file could not be rewritten.
# @example
#   file.replace-or-append-text /etc/environment '^LANG=.*$' 'LANG=en_US.UTF-8'
file.replace-or-append-text() {
  file.replace-text-or-append "$@"
}

# @description Append text through the root execution dispatcher.
#
# Same as file.append-text, but always in a separate root process.
#
# @arg $1 string File path; a symbolic link is refused.
# @arg $2 string Text to append.
# @exitcode 0 The text was appended.
# @exitcode 64 The argument count is not two, or the path is invalid.
# @exitcode 74 The file could not be written.
# @exitcode 77 sudo refused the credentials.
# @example
#   file.append-text-as-root /etc/hosts $'192.0.2.10 build-server\n'
file.append-text-as-root() {
  [[ "$#" -eq 2 ]] || { _arg.invalid; return 64; }
  _bashstock.run-as-root append-text "$@"
}

# @description Replace the first expression match through the root execution dispatcher.
#
# Same as file.replace-text, but always in a separate root process.
#
# @arg $1 string Regular text file to update.
# @arg $2 string Nonempty Bash extended regular expression.
# @arg $3 string Literal one-line replacement text.
# @exitcode 0 The file was processed.
# @exitcode 64 An argument is invalid.
# @exitcode 66 The file is missing or not a regular file.
# @exitcode 74 The file could not be rewritten.
# @exitcode 77 sudo refused the credentials.
# @example
#   file.replace-text-as-root /etc/default/grub '^GRUB_TIMEOUT=.*$' 'GRUB_TIMEOUT=3'
file.replace-text-as-root() {
  [[ "$#" -eq 3 ]] || { _arg.invalid; return 64; }
  _bashstock.run-as-root replace-text "$@"
}

# @description Replace every expression match through the root execution dispatcher.
#
# Same as file.replace-all-text, but always in a separate root process.
#
# @arg $1 string Regular text file to update.
# @arg $2 string Bash extended regular expression that cannot match an empty string.
# @arg $3 string Literal one-line replacement text.
# @exitcode 0 The file was processed.
# @exitcode 64 An argument is invalid.
# @exitcode 66 The file is missing or not a regular file.
# @exitcode 74 The file could not be rewritten.
# @exitcode 77 sudo refused the credentials.
# @example
#   file.replace-all-text-as-root /etc/apt/sources.list 'http://archive' 'https://archive'
file.replace-all-text-as-root() {
  [[ "$#" -eq 3 ]] || { _arg.invalid; return 64; }
  _bashstock.run-as-root replace-all-text "$@"
}

# @description Replace expression matches in files through the root execution dispatcher.
#
# Same as file.replace-text-in-files, but always in a separate root process.
#
# @arg $1 string Nonempty Bash extended regular expression.
# @arg $2 string Literal one-line replacement text.
# @arg $@ string Regular text files to update; at least one.
# @exitcode 0 The files were processed.
# @exitcode 64 An argument is invalid, or fewer than three arguments were given.
# @exitcode 66 A file is missing or not a regular file.
# @exitcode 74 A file could not be rewritten.
# @exitcode 77 sudo refused the credentials.
# @example
#   file.replace-text-in-files-as-root '^Port .*$' 'Port 2222' /etc/ssh/sshd_config
file.replace-text-in-files-as-root() {
  [[ "$#" -ge 3 ]] || { _arg.invalid; return 64; }
  _bashstock.run-as-root replace-text-in-files "$@"
}

# @description Replace all expression matches in files through the root execution dispatcher.
#
# Same as file.replace-all-text-in-files, but always in a separate root process.
#
# @arg $1 string Bash extended regular expression that cannot match an empty string.
# @arg $2 string Literal one-line replacement text.
# @arg $@ string Regular text files to update; at least one.
# @exitcode 0 The files were processed.
# @exitcode 64 An argument is invalid, or fewer than three arguments were given.
# @exitcode 66 A file is missing or not a regular file.
# @exitcode 74 A file could not be rewritten.
# @exitcode 77 sudo refused the credentials.
# @example
#   file.replace-all-text-in-files-as-root 'old-mirror' 'new-mirror' /etc/apt/sources.list.d/*.list
file.replace-all-text-in-files-as-root() {
  [[ "$#" -ge 3 ]] || { _arg.invalid; return 64; }
  _bashstock.run-as-root replace-all-text-in-files "$@"
}

# @description Replace matching text or append it through the root execution dispatcher.
#
# Same as file.replace-text-or-append, but always in a separate root process.
#
# @arg $1 string Regular text file to update.
# @arg $2 string Bash extended regular expression that cannot match an empty string.
# @arg $3 string Literal one-line text.
# @exitcode 0 The file was updated.
# @exitcode 64 An argument is invalid.
# @exitcode 66 The file is missing or not a regular file.
# @exitcode 74 The file could not be rewritten.
# @exitcode 77 sudo refused the credentials.
# @example
#   file.replace-or-append-text-as-root /etc/sysctl.conf '^vm\.swappiness=.*$' 'vm.swappiness=10'
file.replace-or-append-text-as-root() {
  [[ "$#" -eq 3 ]] || { _arg.invalid; return 64; }
  _bashstock.run-as-root replace-or-append-text "$@"
}

# @description Write text to a regular file using an atomic replacement.
#
# New files get mode 0644 whatever the caller's umask is and whether or not
# root writes them; existing metadata is preserved.
#
# @arg $1 string File path; a symbolic link is refused.
# @arg $2 string Text to write exactly; include a trailing newline when one is needed.
# @exitcode 0 The file holds the text.
# @exitcode 64 The path is empty or a symbolic link, or the argument count is not two.
# @exitcode 66 The path exists but is not a regular file.
# @exitcode 74 The temporary file could not be written or moved into place.
# @exitcode other The status of the root helper when elevation was needed.
# @example
#   file.write-text /etc/udev/rules.d/90-device.rules $'SUBSYSTEM=="usb", MODE="0666"\n'
file.write-text() {
  if [[ "$#" -ne 2 || -z "$1" || -L "$1" ]]; then _arg.invalid; return 64; fi
  local file="$1" text="$2" temporary='' new_file=0
  if [[ -e "$file" && ! -f "$file" ]]; then return 66; fi
  if _file.requires-root "$file"; then
    _bashstock.run-as-root write-text "$@"
    return
  fi
  temporary="$(umask 077 && _file.temporary-path "$file")" || return "$?"
  if [[ -e "$file" ]]; then
    _file.copy-metadata-and-content "$file" "$temporary" || { rm -f -- "$temporary"; return 74; }
  else
    new_file=1
  fi
  if ! printf '%s' "$text" >"$temporary"; then rm -f -- "$temporary"; return 74; fi
  if [[ "${new_file}" -eq 1 ]] && ! chmod 0644 "${temporary}"; then
    rm -f -- "${temporary}"
    return 74
  fi
  if ! mv -f -- "$temporary" "$file"; then rm -f -- "$temporary"; return 74; fi
}

# @description Write the regular files below a directory whose content matches an ERE, separated by NUL.
#
# The files are searched in parallel by grep -E.
#
# @arg $1 string Extended regular expression evaluated by grep -E.
# @arg $2 string Optional directory to search. Defaults to the current directory.
# @arg $3 integer Optional number of parallel grep processes. Defaults to the number of online CPUs.
# @arg $4 string Optional binary mode: skip (default) ignores binary files; include searches them as text.
# @stdout NUL-separated paths of the matching files.
# @exitcode 0 At least one file matches.
# @exitcode 1 No file matches.
# @exitcode 64 The expression is invalid, or a mode or count is malformed.
# @exitcode 66 The directory does not exist.
# @exitcode 69 find, xargs, or grep is unavailable.
# @exitcode 74 A file could not be searched.
# @example
#   file.find-by-content 'FIXME|XXX' src | xargs -0 grep -nE 'FIXME|XXX'
file.find-by-content() {
  [[ "$#" -ge 1 && "$#" -le 4 && -n "$1" ]] || { _arg.invalid; return 64; }
  local expression="$1" directory="${2:-.}" processes="${3:-}" binary="${4:-skip}" output='' status=0
  local binary_option=''
  [[ -d "${directory}" ]] || return 66
  case "${binary}" in
    skip) binary_option='-I' ;;
    include) binary_option='-a' ;;
    *) _arg.invalid; return 64 ;;
  esac
  shell.command.require grep || return "$?"
  shell.command.require xargs || return "$?"
  if [[ -z "${processes}" ]]; then
    processes="$(getconf _NPROCESSORS_ONLN 2>/dev/null)" || processes=1
  fi
  ( [[ "${processes}" =~ ^[1-9][0-9]*$ ]] ) || { _arg.invalid; return 64; }
  grep -E -e "${expression}" </dev/null >/dev/null 2>&1 || status="$?"
  [[ "${status}" -ne 2 ]] || { _arg.invalid; return 64; }
  output="$(mktemp -d "${TMPDIR:-/tmp}/bashstock-find.XXXXXX")" || return 74
  status=0
  # The file list is collected first, so a directory that find cannot read
  # fails the search instead of hiding behind the xargs status.
  if ! find "${directory}" -type f -print0 >"${output}/files" 2>/dev/null; then
    rm -rf -- "${output}"
    return 74
  fi
  # xargs reports one status for every grep, so a grep that could not read a
  # file leaves a marker instead; its own status 1 only means no match.
  # shellcheck disable=SC2016 # The worker script expands its own arguments.
  BASHSTOCK_FIND_ERROR="${output}/error" xargs -0 -P "${processes}" -n 64 sh -c '
    grep "$@"
    [ "$?" -le 1 ] || : >"${BASHSTOCK_FIND_ERROR}"
  ' sh -E -l --null "${binary_option}" -e "${expression}" -- \
    <"${output}/files" >"${output}/matches" 2>/dev/null || status="$?"
  if [[ "${status}" -ne 0 || -e "${output}/error" ]]; then
    rm -rf -- "${output}"
    return 74
  fi
  if [[ ! -s "${output}/matches" ]]; then
    rm -rf -- "${output}"
    return 1
  fi
  cat -- "${output}/matches"
  rm -rf -- "${output}"
}

# @description Write the most recently modified regular file whose base name matches a Bash ERE.
#
# Files modified at the same second are ordered by their path bytes, and the
# first one is written.
#
# @arg $1 string Extended regular expression matched against base names.
# @arg $2 string Optional directory to search recursively. Defaults to the current directory.
# @stdout The path of the newest matching file.
# @exitcode 0 A file was written.
# @exitcode 1 No file matches.
# @exitcode 64 The argument count is wrong.
# @exitcode 66 The directory does not exist.
# @example
#   file.latest-by-name '^backup-.*\.tar\.gz$' /var/backups
file.latest-by-name() {
  [[ "$#" -ge 1 && "$#" -le 2 ]] || { _arg.invalid; return 64; }
  local expression="$1" directory="${2:-.}" path='' newest='' newest_time=0 current_time='' LC_ALL=C
  [[ -d "${directory}" ]] || return 66
  while IFS= read -r -d '' path; do
    ( [[ "${path##*/}" =~ ${expression} ]] ) || continue
    current_time="$(file.modified-time-unix-seconds "${path}" 2>/dev/null)" || continue
    if [[ -z "${newest}" ]] || ((current_time > newest_time)) ||
      { ((current_time == newest_time)) && [[ "${path}" < "${newest}" ]]; }; then
      newest="${path}"
      newest_time="${current_time}"
    fi
  done < <(find "${directory}" -type f -print0)
  [[ -n "${newest}" ]] || return 1
  printf '%s\n' "${newest}"
}

# @description Open an editor for a file, using sudoedit only when required.
#
# EDITOR is split on whitespace into a command and its arguments, such as
# code --wait. It defaults to vi.
#
# @arg $1 string File to edit. A missing file is created by the editor.
# @exitcode 0 The editor exited successfully.
# @exitcode 64 The argument count is not one or the path is empty.
# @exitcode 66 The path exists but is not a regular file.
# @exitcode 69 The file is not writable and sudoedit is unavailable.
# @exitcode other The status of the editor.
# @example
#   EDITOR=nano file.edit /etc/hosts
file.edit() {
  [[ "$#" -eq 1 && -n "$1" ]] || { _arg.invalid; return 64; }
  if [[ -e "$1" && ! -f "$1" ]]; then
    return 66
  fi
  if [[ -w "$1" || ( ! -e "$1" && -w "$(path.directory-name "$1")" ) ]]; then
    local IFS=$' \t\n'
    local editor_command=()
    read -r -a editor_command <<<"${EDITOR:-vi}"
    [[ "${#editor_command[@]}" -gt 0 ]] || editor_command=(vi)
    "${editor_command[@]}" "$1"
  else
    command -v sudoedit >/dev/null 2>&1 || return 69
    sudoedit "$1"
  fi
}

# @description Release a file held by other processes.
#
# Each holder receives SIGTERM, and holders left after the timeout receive
# SIGKILL. A signal the current user may not send is sent through
# administrator execution.
#
# @arg $1 string File to release.
# @arg $2 integer Optional seconds to wait after SIGTERM: a non-negative integer. Defaults to 2.
# @exitcode 0 No process holds the file.
# @exitcode 64 The arguments are invalid, the timeout is not a non-negative integer, or the file does not exist.
# @exitcode 69 lsof is unavailable.
# @exitcode 74 The clock could not be read.
# @exitcode 75 The file is still open after SIGKILL.
# @example
#   file.release "${HOME}/.local/share/app/database.lock" 5
file.release() {
  [[ "$#" -ge 1 && "$#" -le 2 && -f "$1" ]] || { _arg.invalid; return 64; }
  local timeout="${2:-2}" start='' pid=''
  ( [[ "${timeout}" =~ ^[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  command -v lsof >/dev/null 2>&1 || return 69
  start="$(date +%s)" || return 74
  while read -r pid; do
    [[ -n "$pid" ]] || continue
    kill -TERM "$pid" 2>/dev/null || shell.command.run-as-root kill -TERM "$pid" 2>/dev/null || true
  done < <(lsof -t -- "$1" 2>/dev/null)
  while (( $(date +%s) - start < timeout )); do
    lsof -t -- "$1" >/dev/null 2>&1 || return 0
    sleep 0.1
  done
  while read -r pid; do
    kill -KILL "$pid" 2>/dev/null || shell.command.run-as-root kill -KILL "$pid" 2>/dev/null || true
  done < <(lsof -t -- "$1" 2>/dev/null)
  if lsof -t -- "$1" >/dev/null 2>&1; then
    return 75
  fi
}

# @description Write the directories and text files below a path, with the contents of each text file.
#
# Directories are written as paths. Regular files whose MIME type is text/*
# are written by _file.print-text; other files are skipped.
#
# @arg $1 string Optional starting path. Defaults to the current directory.
# @arg $2 integer Optional minimum depth. Defaults to 1.
# @arg $3 integer Optional maximum depth. Unlimited when omitted.
# @stdout Directory paths and the contents of text files.
# @exitcode 0 The tree was written.
# @exitcode 64 The arguments are invalid.
# @exitcode 66 The path does not exist.
# @exitcode 69 file is unavailable.
# @exitcode other The status of the file that could not be written.
# @example
#   file.tree-with-contents src 1 2 > context.txt
file.tree-with-contents() {
  [[ "$#" -le 3 ]] || { _arg.invalid; return 64; }
  local path="${1:-.}" minimum="${2:-1}" maximum="${3:-}" entry=''
  [[ -e "${path}" ]] || return 66
  ( [[ "${minimum}" =~ ^[0-9]+$ && ( -z "${maximum}" || "${maximum}" =~ ^[0-9]+$ ) ]] ) || { _arg.invalid; return 64; }
  shell.command.require file || return "$?"
  local arguments=("${path}" -mindepth "${minimum}")
  [[ -z "${maximum}" ]] || arguments+=(-maxdepth "${maximum}")
  while IFS= read -r -d '' entry; do
    if [[ -d "${entry}" && ! -L "${entry}" ]]; then
      printf '%s\n' "${entry}"
    elif [[ -f "${entry}" && ! -L "${entry}" ]]; then
      _file.print-text "${entry}" || return "$?"
    fi
  done < <(find "${arguments[@]}" -print0)
}

# @description Write a text file between header lines; files of other MIME types write nothing.
# @internal
_file.print-text() {
  [[ "$#" -eq 1 && -f "$1" ]] || return 64
  local type=''
  type="$(file --brief --mime-type -- "$1")" || return 74
  [[ "${type}" == text/* ]] || return 0
  printf '==> %s <==\n' "$1"
  cat -- "$1" || return 74
  [[ -z "$(tail -c 1 -- "$1")" ]] || printf '\n'
}

# @description Write the last modification time of a file as Unix seconds.
#
# @arg $1 string File or symbolic link.
# @stdout The modification time in seconds since 1970-01-01 UTC.
# @exitcode 0 The time was written.
# @exitcode 64 The argument count is not one or the path is empty.
# @exitcode 66 The path does not exist.
# @exitcode 69 stat is unavailable or the operating system is unsupported.
# @exitcode 74 stat failed.
# @example
#   file.modified-time-unix-seconds /etc/hosts
file.modified-time-unix-seconds() {
  [[ "$#" -eq 1 && -n "$1" ]] || { _arg.invalid; return 64; }
  [[ -e "$1" || -L "$1" ]] || return 66
  shell.command.require stat || return "$?"
  case "$(system.operating-system)" in
    darwin) stat -f '%m' -- "$1" || return 74 ;;
    linux) stat -c '%Y' -- "$1" || return 74 ;;
    *) return 69 ;;
  esac
}

# @description Install ripgrep with Homebrew on macOS.
#
# @arg $1 string Optional package version. Defaults to the package manager's current version.
# @exitcode 0 ripgrep is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   file.ripgrep.install
file.ripgrep.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  _package.install-version ripgrep "${1:-}"
}
