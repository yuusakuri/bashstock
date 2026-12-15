#!/usr/bin/env bash
# @file bashstock
# @brief The installed BashStock library and the documentation of its functions.
# @description Functions update the installed library, report its loaded version, and show function documentation in the terminal.

# @description Write the version of the loaded BashStock library.
#
# The version is the release that installed the library, such as 0.6.0.
#
# @noargs
# @stdout The version.
# @exitcode 0 The version was written.
# @exitcode 64 An argument was given.
# @example
#   bashstock.version
#   # 0.6.0
bashstock.version() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  printf '%s\n' "${BASHSTOCK_VERSION}"
}

# @description Update an installer-managed copy of BashStock to the latest published release.
#
# Run the official installer with the current installation settings. If the download
# returns an invalid installer, retry the download up to twice. Open a
# new terminal to load the updated functions and version.
#
# @noargs
# @stdout Confirmation when the update completes.
# @stderr The reason the update failed.
# @exitcode 0 The installer completed.
# @exitcode 64 An argument was given.
# @exitcode 65 The downloaded response is still not a valid Bash installer after retries.
# @exitcode 66 The loaded library is outside the install directory for the current environment.
# @exitcode 69 A required command is unavailable.
# @exitcode 74 A temporary file could not be created.
# @exitcode other The status of curl or the installer.
# @example
#   bashstock.update
bashstock.update() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local directory="${XDG_DATA_HOME:-${HOME:-}/.local/share}/bashstock" installer='' required=''
  if [[ ! -f "${directory}/bashstock.sh" ||
    ! "${directory}/bashstock.sh" -ef "${_BASHSTOCK_FILE}" ]]; then
    _console.write-error 'Update failed. Load BashStock from the install directory for this environment.'
    return 66
  fi
  for required in curl bash mktemp sleep; do
    shell.command.require "${required}" || return "$?"
  done
  (
    local attempt=0 first_line='' reason='' status=0
    installer="$(mktemp "${TMPDIR:-/tmp}/bashstock-update.XXXXXX")" || {
      _console.write-error 'Update failed. Could not create a temporary installer file.'
      return 74
    }
    trap 'rm -f -- "${installer}"' EXIT
    for attempt in 1 2 3; do
      curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
        --connect-timeout 10 --max-time 30 --output "${installer}" \
        https://raw.githubusercontent.com/yuusakuri/bashstock/main/install.sh || {
        status="$?"
        _console.write-error 'Update failed. Could not download the installer.'
        return "${status}"
      }
      if [[ ! -s "${installer}" ]]; then
        reason='The installer download was empty.'
      elif ! IFS= read -r first_line <"${installer}" || [[ "${first_line}" != '#!/usr/bin/env bash' ]]; then
        reason='The download did not contain the BashStock installer.'
      elif ! bash -n "${installer}" 2>/dev/null; then
        reason='The downloaded installer contains invalid Bash syntax.'
      else
        bash "${installer}" >/dev/null || {
          status="$?"
          _console.write-error 'Update failed. Could not install the release.'
          return "${status}"
        }
        printf '%s\n' 'BashStock update complete. Open a new terminal to use it.'
        return 0
      fi
      if [[ "${attempt}" -lt 3 ]]; then
        sleep "${attempt}"
      fi
    done
    _console.write-error "Update failed after 3 download attempts. ${reason}"
    return 65
  )
}

# @description Write the line number and source file of a function, separated by a tab.
# @internal
_bashstock.help.location() {
  [[ "$#" -eq 1 && -n "$1" ]] || return 64
  local location=''
  location="$(
    shopt -s extdebug
    declare -F "$1"
  )" || return 1
  # declare -F with extdebug writes "NAME LINE FILE"; the file may contain spaces.
  location="${location#"$1" }"
  printf '%s\t%s\n' "${location%% *}" "${location#* }"
}

# @description Write the shdoc comment block directly above a line of a file.
# @internal
_bashstock.help.comment-block() {
  ( [[ "$#" -eq 2 && "$1" =~ ^[0-9]+$ && -f "$2" ]] ) || return 64
  awk -v target="$1" '
    FNR >= target { exit }
    /^[[:space:]]*#/ { block[++count] = $0; next }
    { count = 0 }
    END { for (index_ = 1; index_ <= count; index_++) print block[index_] }
  ' "$2"
}

# @description Format a shdoc comment block as terminal help.
# @internal
_bashstock.help.format() {
  [[ "$#" -eq 1 && -n "$1" ]] || return 64
  awk -v name="$1" '
    function add(key, text) { items[key] = items[key] text "\n" }
    {
      sub(/^[[:space:]]*#/, "")
      line = $0
      if (line ~ /^ @[a-z]+/) {
        tag = line
        sub(/^ @/, "", tag)
        text = tag
        sub(/^[a-z]+[[:space:]]*/, "", text)
        sub(/[[:space:]].*$/, "", tag)
        section = tag
        if (tag == "description") { add("description", text) }
        else if (tag == "example") { }
        else if (tag == "noargs") { add("arg", "This function takes no arguments.") }
        else if (tag == "arg" || tag == "option" || tag == "stdout" || tag == "stderr" ||
                 tag == "stdin" || tag == "exitcode" || tag == "see" || tag == "set") {
          add(tag, text)
        }
        next
      }
      sub(/^ /, "", line)
      if (section == "description") { add("description", line) }
      else if (section == "example") { sub(/^  /, "", line); add("example", line) }
      else if (section != "" && line != "") {
        # A continuation line belongs to the last item of the current tag.
        sub(/\n$/, "", items[section])
        add(section, " " line)
      }
    }
    function show(title, key, text) {
      text = items[key]
      sub(/\n+$/, "", text)
      if (text == "") return
      printf "\n%s\n", title
      gsub(/\n/, "\n    ", text)
      printf "    %s\n", text
    }
    END {
      printf "NAME\n    %s\n", name
      show("DESCRIPTION", "description")
      show("ARGUMENTS", "arg")
      show("OPTIONS", "option")
      show("STANDARD INPUT", "stdin")
      show("STANDARD OUTPUT", "stdout")
      show("STANDARD ERROR", "stderr")
      show("VARIABLES", "set")
      show("EXIT CODES", "exitcode")
      show("EXAMPLE", "example")
      show("SEE ALSO", "see")
    }
  '
}

# @description Show the documentation of a BashStock function, like Get-Help in PowerShell.
#
# The help is read from the shdoc comment block above the function definition,
# so it is the same text that docs/reference describes.
#
# @arg $1 string Name of a loaded function, such as string.trim.
# @stdout The function name, description, arguments, options, outputs, exit codes, and example.
# @exitcode 0 The help was written.
# @exitcode 1 No function has that name.
# @exitcode 64 The argument count is not one.
# @exitcode 66 The function has no documentation or its source file cannot be read.
# @example
#   bashstock.help.show string.trim
bashstock.help.show() {
  [[ "$#" -eq 1 && -n "$1" ]] || { _arg.invalid; return 64; }
  local location='' line='' file='' block=''
  if ! declare -F "$1" >/dev/null 2>&1; then
    _console.write-error "No function is named $1."
    return 1
  fi
  location="$(_bashstock.help.location "$1")" || return 66
  line="${location%%$'\t'*}"
  file="${location#*$'\t'}"
  [[ -r "${file}" ]] || return 66
  block="$(_bashstock.help.comment-block "${line}" "${file}")" || return 66
  if [[ "${block}" != *'@description'* ]]; then
    _console.write-error "$1 has no documentation."
    return 66
  fi
  printf '%s\n' "${block}" | _bashstock.help.format "$1"
}

# @description Write public function names for Tab completion of bashstock.help.show.
# @internal
_bashstock.help.show-args() {
  declare -F | awk '{ print $3 }' | grep -E '^[a-z][a-z0-9-]*(\.[a-z0-9][a-z0-9-]*)+$'
}

# @description Search loaded public BashStock function names by extended regular expression.
#
# Matching is case-sensitive and can match any part of a name. Omit the
# expression to list all public function names. A leading -- ends options.
#
# @arg $1 string Optional Bash extended regular expression.
# @stdout Matching function names in name order, one per line.
# @exitcode 0 At least one name matched.
# @exitcode 1 No name matched.
# @exitcode 64 The regular expression or argument count is invalid.
# @exitcode 74 A matching name could not be written.
# @example
#   bashstock.help.search '^docker\..*\.install$'
#   bashstock.help.search '\.(install|select)$'
bashstock.help.search() {
  [[ "${1-}" != -- ]] || shift
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  (
    local pattern="${1:-.*}" library="${BASH_SOURCE[0]}" name='' definition='' location='' status=0
    local matching_function_names=()
    shopt -u nocasematch
    # Validate even if the pattern matches no function.
    regex.is-match '' "${pattern}" 2>/dev/null || status="$?"
    if [[ "${status}" -eq 64 ]]; then
      _console.write-error 'Invalid extended regular expression.'
      return 64
    fi
    while IFS= read -r name; do
      [[ "${name}" =~ ${pattern} ]] && matching_function_names+=("${name}")
    done < <(_bashstock.help.show-args | LC_ALL=C sort)
    [[ "${#matching_function_names[@]}" -gt 0 ]] || return 1
    shopt -s extdebug
    status=1
    while IFS= read -r definition; do
      # Bash returns NAME LINE FILE. The file name may contain spaces.
      name="${definition%% *}"
      location="${definition#* }"
      [[ "${location#* }" == "${library}" ]] || continue
      printf '%s\n' "${name}" || return 74
      status=0
    done < <(declare -F "${matching_function_names[@]}")
    return "${status}"
  )
}

# @description Write the line where the documentation and the definition of a function start and end.
# @internal
# @arg $1 int Line of the definition.
# @arg $2 string Source file.
# @stdout The first and the last line of the function and its comment, separated by a space.
_bashstock.help.source-range() {
  ( [[ "$#" -eq 2 && "$1" =~ ^[0-9]+$ && -f "$2" ]] ) || return 64
  local first='' last=''
  first="$(awk -v target="$1" '
    NR < target { line[NR] = $0 }
    NR == target {
      first = target
      while (first > 1 && line[first - 1] ~ /^[[:space:]]*#/) first--
      print first
      exit
    }
  ' "$2")" || return 1
  # The definition ends at the first line ending in } that completes it as Bash
  # syntax, so braces inside embedded scripts and code after it are not taken.
  while IFS= read -r last; do
    if sed -n "$1,${last}p" "$2" | bash -n 2>/dev/null; then
      printf '%s %s\n' "${first}" "${last}"
      return 0
    fi
  done < <(awk -v target="$1" 'NR >= target && /\}[[:space:]]*$/ { print NR }' "$2")
  return 1
}

# @description Write where a BashStock function is defined, as FILE:LINE.
#
# Editors such as VS Code open the place with code -g, and the output also
# tells which library file is loaded.
#
# @arg $1 string Name of a loaded function, including internal ones such as _mac.preferences.apply.
# @stdout The source file and the line of the definition, separated by a colon.
# @exitcode 0 The location was written.
# @exitcode 1 No function has that name.
# @exitcode 64 The argument count is not one.
# @exitcode 66 The source file of the function cannot be found.
# @example
#   bashstock.help.location mac.setup
#   code -g "$(bashstock.help.location mac.setup)"
bashstock.help.location() {
  [[ "$#" -eq 1 && -n "$1" ]] || { _arg.invalid; return 64; }
  local location=''
  if ! declare -F "$1" >/dev/null 2>&1; then
    _console.write-error "No function is named $1."
    return 1
  fi
  location="$(_bashstock.help.location "$1")" || return 66
  printf '%s:%s\n' "${location#*$'\t'}" "${location%%$'\t'*}"
}

# @description Show the source code of a BashStock function, with its documentation comment and location.
#
# The code is read from the loaded library file, so it keeps the comments that
# type and declare -f drop. The first line names the file and the line, as
# bashstock.help.location writes them. In Zsh, where each function only calls Bash, this
# shows the code that Bash runs.
#
# @arg $1 string Name of a loaded function, including internal ones such as _mac.preferences.apply.
# @stdout A "# FILE:LINE" line, then the documentation comment and the definition.
# @exitcode 0 The source was written.
# @exitcode 1 No function has that name.
# @exitcode 64 The argument count is not one.
# @exitcode 66 The source file of the function cannot be read.
# @example
#   bashstock.help.source mac.setup
#   bashstock.help.source mac.setup | less
bashstock.help.source() {
  [[ "$#" -eq 1 && -n "$1" ]] || { _arg.invalid; return 64; }
  local location='' line='' file='' range='' first='' last=''
  if ! declare -F "$1" >/dev/null 2>&1; then
    _console.write-error "No function is named $1."
    return 1
  fi
  location="$(_bashstock.help.location "$1")" || return 66
  line="${location%%$'\t'*}"
  file="${location#*$'\t'}"
  [[ -r "${file}" ]] || return 66
  range="$(_bashstock.help.source-range "${line}" "${file}")" || return 66
  first="${range%% *}"
  last="${range#* }"
  printf '# %s:%s\n' "${file}" "${line}"
  sed -n "${first},${last}p" "${file}"
}

# @description Write function names for Tab completion of bashstock.help.source.
# @internal
_bashstock.help.source-args() {
  _bashstock.help.show-args
}

# @description Write function names for Tab completion of bashstock.help.location.
# @internal
_bashstock.help.location-args() {
  _bashstock.help.show-args
}
