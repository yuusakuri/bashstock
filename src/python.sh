#!/usr/bin/env bash
# @file python
# @brief Python execution, Python installation, and pipx.
# @description Run Python scripts with UTF-8 I/O, install Python 3, and manage pipx.

# shellcheck disable=SC2119,SC2120

# @description Run a script once with the python3 found in PATH.
#
# The interpreter is resolved through PATH, so a shell function named python3
# does not replace it. Standard input, standard output, and the script's
# arguments are read as UTF-8 whatever the locale is, and bytes that are not
# UTF-8 pass through unchanged. Python 3.6 would otherwise read them as ASCII
# in the C or POSIX locale, so text read from a UTF-8 file would neither print
# nor match the arguments.
# @internal
# @arg $1 string -c.
# @arg $2 string Python script.
# @arg $@ string Arguments of the script.
python.run() {
  [[ "$#" -ge 2 && "$1" == '-c' ]] || { _arg.invalid; return 64; }
  local interpreter=''
  interpreter="$(type -P python3)" || return 69
  [[ -n "${interpreter}" ]] || return 69
  PYTHONIOENCODING='utf-8:surrogateescape' "${interpreter}" -c 'import os, sys
sys.argv[1:] = [os.fsencode(argument).decode("utf-8", "surrogateescape") for argument in sys.argv[1:]]
'"$2" "${@:3}"
}

# @description Run a script on the JSON document read from standard input.
#
# The script reads the decoded document from the global variable data and its
# own arguments from sys.argv[1:]. Input that is not JSON, or whose structure
# the script cannot read, ends with the given status instead of a traceback.
# @internal
# @arg $1 int Status for input that is not the expected JSON.
# @arg $2 string Python script.
# @arg $@ string Arguments of the script.
_python.run-json() {
  [[ "$#" -ge 2 && -n "$2" ]] || return 64
  ( [[ "$1" =~ ^[0-9]+$ ]] ) || return 64
  python.run -c '
import json
import sys
status = int(sys.argv[1])
script = sys.argv[2]
del sys.argv[1:3]
try:
    data = json.load(sys.stdin)
    exec(compile(script, "<bashstock>", "exec"), {"__name__": "__main__", "data": data})
except (ValueError, LookupError, TypeError, AttributeError):
    sys.exit(status)
' "$@"
}

# @description Install Python 3 from the platform package manager.
# @arg $1 string Optional package version. Defaults to the current version.
# @exitcode 0 Python 3 is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   python.install
python.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local platform=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin) _package.install-version python "${1:-}" ;;
    ubuntu | fedora) _package.install-version python3 "${1:-}" ;;
  esac
}

# @description Write the major.minor.patch version of the Python 3 interpreter.
# @internal
_python.pipx.python-version() {
  [[ "$#" -eq 0 ]] || return 64
  shell.command.require python3 || return "$?"
  python3 -c 'import sys; print("%d.%d.%d" % sys.version_info[:3])' || return 74
}

# @description Write pipx releases on PyPI whose Requires-Python accepts PYTHON_VERSION.
# @internal
_python.pipx.official-versions() {
  ( [[ "$#" -eq 1 && "$1" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ) || return 64
  local json='' versions=''
  json="$(_package.fetch https://pypi.org/pypi/pipx/json)" || return "$?"
  versions="$(printf '%s' "${json}" | _python.run-json 74 '
import re
import sys
python_version = [int(part) for part in sys.argv[1].split(".")]

def compare(left, right):
    size = max(len(left), len(right))
    left = left + [0] * (size - len(left))
    right = right + [0] * (size - len(right))
    return (left > right) - (left < right)

def accepts(specifiers):
    for specifier in specifiers.split(","):
        specifier = specifier.strip()
        if not specifier:
            continue
        match = re.fullmatch(r"(~=|==|!=|<=|>=|<|>)\s*([0-9]+(?:\.[0-9]+)*)(\.\*)?", specifier)
        if not match:
            return False
        operator, raw_version, wildcard = match.groups()
        version = [int(part) for part in raw_version.split(".")]
        if wildcard:
            same = compare(python_version[:len(version)], version) == 0
            if (operator == "==" and not same) or (operator == "!=" and same):
                return False
            if operator not in ("==", "!="):
                return False
            continue
        order = compare(python_version, version)
        if operator == ">=" and order < 0:
            return False
        if operator == ">" and order <= 0:
            return False
        if operator == "<=" and order > 0:
            return False
        if operator == "<" and order >= 0:
            return False
        if operator == "==" and order != 0:
            return False
        if operator == "!=" and order == 0:
            return False
        if operator == "~=" and (order < 0 or len(version) < 2 or compare(python_version[:len(version) - 1], version[:-1]) != 0):
            return False
    return True

for release, files in data["releases"].items():
    files = [file_info for file_info in files or [] if not file_info.get("yanked")]
    if files and re.fullmatch(r"[0-9]+(?:\.[0-9]+)*", release) and accepts(files[0].get("requires_python") or ""):
        print(release)
' "$1")" || return "$?"
  printf '%s\n' "${versions}" | _package.sort-stable-versions
}

# @description Write pipx versions available from the selected source.
#
# The official source lists the PyPI releases that the installed Python 3
# can run.
#
# @arg $1 string Optional source: os (default) or official.
# @stdout pipx versions, one per line, oldest first.
# @exitcode 0 The versions were written.
# @exitcode 64 The source is not os or official.
# @exitcode 69 Python 3 is missing for the official source.
# @exitcode 74 The PyPI index could not be downloaded or read.
# @example
#   python.pipx.versions official | tail -n 1
python.pipx.versions() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local source="${1:-os}" python_version=''
  [[ "${source}" == os || "${source}" == official ]] || { _arg.invalid; return 64; }
  if [[ "${source}" == os ]]; then
    _package.versions pipx
    return
  fi
  python_version="$(_python.pipx.python-version)" || return "$?"
  _python.pipx.official-versions "${python_version}"
}

# @description Succeed when PEP 668 marks the Python 3 interpreter as managed by the system.
#
# Ubuntu 23.04 and later mark their Python this way, and pip then refuses
# pip install --user.
# @internal
_python.pipx.python-is-externally-managed() {
  [[ "$#" -eq 0 ]] || return 64
  python3 -c 'import os, sys, sysconfig
sys.exit(0 if os.path.isfile(os.path.join(sysconfig.get_path("stdlib"), "EXTERNALLY-MANAGED")) else 1)'
}

# @description Install a pipx release into its own virtual environment and link it from ~/.local/bin.
#
# Each installation gets a new environment, and the launcher moves to it only
# after pip succeeds, so a failed update leaves the working pipx in place.
# Environments that the launcher no longer uses are removed afterwards.
# @internal
# @arg $1 string pipx version.
_python.pipx.install-official-venv() {
  [[ "$#" -eq 1 && -n "$1" ]] || return 64
  local root="${HOME}/.local/lib/pipx-official" venv='' old='' status=0
  mkdir -p -- "${root}" "${HOME}/.local/bin" || return 74
  venv="$(mktemp -d "${root}/$1.XXXXXX")" || return 74
  python3 -m venv "${venv}" || status=74
  if [[ "${status}" -eq 0 ]]; then
    "${venv}/bin/python" -m pip install "pipx==$1" || status="$?"
  fi
  if [[ "${status}" -eq 0 ]]; then
    ln -sfn "${venv}/bin/pipx" "${HOME}/.local/bin/pipx" || status=74
  fi
  if [[ "${status}" -ne 0 ]]; then
    rm -rf -- "${venv}"
    return "${status}"
  fi
  for old in "${root}"/*; do
    [[ "${old}" == "${venv}" ]] || rm -rf -- "${old}"
  done
}

# @description Install pipx from the selected package source.
#
# The os source installs the package of the system package manager. The
# official source installs the release from PyPI for the current user with
# pip, as the pipx documentation describes for systems without a package.
# Where PEP 668 forbids pip install --user, as on Ubuntu 23.04 and later, the
# release goes into its own virtual environment under ~/.local/lib/pipx-official,
# linked from ~/.local/bin/pipx.
# A source that cannot provide pipx returns an error instead of switching to
# the other source. On Ubuntu, python3-venv is installed with either source,
# because pipx creates a virtual environment for every application.
#
# @arg $1 string Optional version from python.pipx.versions for the same source.
# @arg $2 string Optional source: os (default) or official.
# @stderr A message when the source cannot provide pipx.
# @exitcode 0 pipx is installed.
# @exitcode 64 The source is not os or official.
# @exitcode 69 The source cannot provide pipx, or the installed version differs.
# @exitcode 74 A pipx download or file operation failed.
# @exitcode other The status of the package manager or pip.
# @example
#   python.pipx.install-package
python.pipx.install-package() {
  [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }
  local version="${1:-}" source="${2:-os}" platform='' versions='' installed=''
  [[ "${source}" == os || "${source}" == official ]] || { _arg.invalid; return 64; }
  platform="$(_package.platform)" || return "$?"
  if [[ "${source}" == os ]]; then
    versions="$(python.pipx.versions os)" || return "$?"
    if [[ -z "${versions}" ]]; then
      _console.write-error 'The system packages do not provide pipx; use the official source.'
      return 69
    fi
    if [[ -n "${version}" ]]; then
      version="$(_package.select-listed-version "${versions}" "${version}" pipx)" || return "$?"
    fi
    _package.install-version pipx "${version}" || return "$?"
    if [[ "${platform}" == ubuntu ]]; then
      # Ubuntu ships venv separately, and the pipx package of 20.04 does not require it.
      _package.install python3-venv || return "$?"
    fi
  else
    case "${platform}" in
      ubuntu) _package.refresh && _package.install python3-pip python3-venv || return "$?" ;;
      fedora) _package.install python3-pip || return "$?" ;;
      *)
        _console.write-error 'Install pipx from Homebrew with the os source on macOS.'
        return 69
        ;;
    esac
    versions="$(python.pipx.versions official)" || return "$?"
    version="$(_package.select-listed-version "${versions}" "${version}" pipx)" || return "$?"
    if _python.pipx.python-is-externally-managed; then
      _python.pipx.install-official-venv "${version}" || return "$?"
    else
      python3 -m pip install --user "pipx==${version}" || return "$?"
    fi
    installed="$("${HOME}/.local/bin/pipx" --version)" || return 69
    if [[ "${installed}" != "${version}" ]]; then
      _console.write-error "pip installed pipx ${installed} instead of ${version}."
      return 69
    fi
  fi
}

# @description Add the pipx application directory to PATH.
#
# @noargs
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   python.pipx.register-path
python.pipx.register-path() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  dir.ensure-exists "${HOME}/.local/bin" || return 74
  env.add-path "${HOME}/.local/bin"
}

# @description Install pipx and add its application directory to PATH.
#
# @arg $1 string Optional pipx version.
# @arg $2 string Optional package source (os or official).
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   python.pipx.install
python.pipx.install() {
  python.pipx.install-package "$@" || return "$?"
  python.pipx.register-path
}
