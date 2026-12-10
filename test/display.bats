#!/usr/bin/env bats

load test_helper
bats_require_minimum_version 1.5.0

# @description Select the operating system seen by the library.
use_platform() {
  PLATFORM="$1"
  # shellcheck disable=SC2317
  _platform.identifier() { printf '%s\n' "${PLATFORM}"; }
  # shellcheck disable=SC2317
  system.operating-system() {
    if [[ "${PLATFORM}" == 'darwin' ]]; then printf 'darwin\n'; else printf 'linux\n'; fi
  }
}

# @description Put a fake PyGObject on PYTHONPATH that reads the monitors from FAKE_STATE and logs the applied layout.
use_fake_mutter() {
  local root="${BATS_TEST_TMPDIR}/python"
  mkdir -p "${root}/gi/repository"
  printf 'def require_version(name, version):\n    pass\n' >"${root}/gi/__init__.py"
  cat >"${root}/gi/repository/__init__.py" <<'PY'
import json
import os


class _Error(Exception):
    def __init__(self, message):
        super().__init__(message)
        self.message = message


class GLib:
    Error = _Error

    class Variant:
        def __init__(self, signature, value):
            self.signature = signature
            self.value = value


class _Result:
    def __init__(self, value):
        self.value = value

    def unpack(self):
        return self.value


class _Bus:
    def call_sync(self, name, path, interface, method, parameters, *rest):
        assert (name, path, interface) == ("org.gnome.Mutter.DisplayConfig", "/org/gnome/Mutter/DisplayConfig",
                                           "org.gnome.Mutter.DisplayConfig")
        if method == "GetCurrentState":
            if os.environ.get("FAKE_STATE_ERROR"):
                raise _Error("no GNOME session")
            with open(os.environ["FAKE_STATE"]) as stream:
                return _Result(tuple(json.load(stream)))
        if method == "ApplyMonitorsConfig":
            if os.environ.get("FAKE_APPLY_ERROR"):
                raise _Error("invalid layout")
            with open(os.environ["FAKE_APPLY_LOG"], "w") as stream:
                json.dump([parameters.signature, parameters.value], stream,
                          default=lambda variant: [variant.signature, variant.value])
            return _Result(())
        raise AssertionError(method)


class Gio:
    class BusType:
        SESSION = 1

    class DBusCallFlags:
        NONE = 0

    @staticmethod
    def bus_get_sync(kind, cancellable):
        return _Bus()
PY
  export PYTHONPATH="${root}"
  export FAKE_STATE="${BATS_TEST_TMPDIR}/state.json" FAKE_APPLY_LOG="${BATS_TEST_TMPDIR}/apply.json"
  rm -f "${FAKE_APPLY_LOG}"
}

# @description Write a built-in panel and an external 4K monitor, arranged as the given logical monitors, with optional properties.
write_two_monitors() {
  local properties="${2:-}"
  [[ -n "${properties}" ]] || properties='{"layout-mode": 1}'
  cat >"${FAKE_STATE}" <<JSON
[7,
 [[["eDP-1", "BOE", "0x0a", "0"],
   [["1920x1200@60", 1920, 1200, 60.0, 1.0, [1.0, 2.0], {"is-preferred": true, "is-current": true}],
    ["1920x1080@60", 1920, 1080, 60.0, 1.0, [1.0, 2.0], {}]],
   {"is-builtin": true}],
  [["HDMI-1", "DEL", "U2720Q", "1"],
   [["3840x2160@60", 3840, 2160, 60.0, 2.0, [1.0, 2.0], {"is-preferred": true}],
    ["1920x1080@30", 1920, 1080, 30.0, 1.0, [1.0, 2.0], {}],
    ["1920x1080@60", 1920, 1080, 60.0, 1.0, [1.0, 2.0], {}]],
   {}]],
 $1,
 ${properties}]
JSON
}

@test "display mode on macOS passes the mode to the Core Graphics script and rejects other modes" {
  use_platform darwin
  OSASCRIPT_LOG="${BATS_TEST_TMPDIR}/osascript.log"
  shell.command.require() { [ "$1" = osascript ]; }
  osascript() {
    # The language, the inline script, and the mode as the only script argument.
    [ "$1" = -l ] && [ "$2" = JavaScript ] && [ "$3" = -e ] && [ "$#" -eq 5 ] || return 99
    [[ "$4" == *CGConfigureDisplayMirrorOfDisplay* ]] || return 98
    # The display IDs go into a buffer of a fixed size, not a one-value Ref().
    [[ "$4" == *'NSMutableData.dataWithLength(max * 4)'* && "$4" != *'ids = Ref()'* ]] || return 97
    # A mirror uses the largest external display as its source at its default mode.
    [[ "$4" == *'CGDisplayIsBuiltin'* && "$4" == *'CGConfigureDisplayWithDisplayMode'* ]] || return 96
    printf '%s\n' "$5" >>"${OSASCRIPT_LOG}"
    return "${OSASCRIPT_STATUS:-0}"
  }

  run display.set-mode
  [ "${status}" -eq 0 ]
  run display.set-mode mirror
  [ "${status}" -eq 0 ]
  run display.set-mode extend
  [ "${status}" -eq 0 ]
  [ "$(<"${OSASCRIPT_LOG}")" = 'mirror
mirror
extend' ]
  OSASCRIPT_STATUS=1 run display.set-mode extend
  [ "${status}" -eq 1 ]

  : >"${OSASCRIPT_LOG}"
  run --separate-stderr display.set-mode mirrored
  [ "${status}" -eq 64 ]
  [[ "${stderr}" == *'Unknown display mode: mirrored (use mirror or extend)'* ]]
  run display.set-mode Mirror
  [ "${status}" -eq 64 ]
  run display.set-mode mirror extend
  [ "${status}" -eq 64 ]
  [ ! -s "${OSASCRIPT_LOG}" ]

  shell.command.require() { return 69; }
  run display.set-mode
  [ "${status}" -eq 69 ]
  use_platform windows
  shell.command.require() { return 0; }
  run display.set-mode extend
  [ "${status}" -eq 69 ]
  [ ! -s "${OSASCRIPT_LOG}" ]
}

@test "display mirror on GNOME shows the largest common resolution on every monitor" {
  use_fake_mutter
  use_platform ubuntu
  write_two_monitors '[[0, 0, 1.0, 0, true, [["eDP-1", "BOE", "0x0a", "0"]], {}],
  [1920, 0, 2.0, 0, false, [["HDMI-1", "DEL", "U2720Q", "1"]], {}]]'
  run --separate-stderr display.set-mode mirror
  [ "${status}" -eq 0 ]
  # One logical monitor, primary, with the fastest 1920x1080 mode of each monitor.
  [ "$(<"${FAKE_APPLY_LOG}")" = '["(uua(iiduba(ssa{sv}))a{sv})", [7, 2, [[0, 0, 1.0, 0, true, [["eDP-1", "1920x1080@60", {}], ["HDMI-1", "1920x1080@60", {}]]]], {}]]' ]
  [[ "${stderr}" == *'choose Keep Changes'* ]]

  # Monitors that already mirror stay unchanged.
  rm -f "${FAKE_APPLY_LOG}"
  write_two_monitors '[[0, 0, 1.0, 0, true, [["HDMI-1", "DEL", "U2720Q", "1"], ["eDP-1", "BOE", "0x0a", "0"]], {}]]'
  run display.set-mode
  [ "${status}" -eq 0 ]
  [ ! -e "${FAKE_APPLY_LOG}" ]
}

@test "display extend on GNOME places each monitor at its preferred mode, the primary first" {
  use_fake_mutter
  use_platform fedora
  write_two_monitors '[[0, 0, 1.0, 0, true, [["HDMI-1", "DEL", "U2720Q", "1"], ["eDP-1", "BOE", "0x0a", "0"]], {}]]'
  run display.set-mode extend
  [ "${status}" -eq 0 ]
  # HDMI-1 was primary; at scale 2 its 3840 pixels take 1920 logical pixels.
  [ "$(<"${FAKE_APPLY_LOG}")" = '["(uua(iiduba(ssa{sv}))a{sv})", [7, 2, [[0, 0, 2.0, 0, true, [["HDMI-1", "3840x2160@60", {}]]], [1920, 0, 1.0, 0, false, [["eDP-1", "1920x1200@60", {}]]]], {}]]' ]

  rm -f "${FAKE_APPLY_LOG}"
  write_two_monitors '[[0, 0, 1.0, 0, true, [["eDP-1", "BOE", "0x0a", "0"]], {}],
  [1920, 0, 2.0, 0, false, [["HDMI-1", "DEL", "U2720Q", "1"]], {}]]'
  run display.set-mode extend
  [ "${status}" -eq 0 ]
  [ ! -e "${FAKE_APPLY_LOG}" ]

  # On X11 every monitor shares one scale, and the physical layout mode is kept.
  write_two_monitors '[[0, 0, 1.0, 0, true, [["HDMI-1", "DEL", "U2720Q", "1"], ["eDP-1", "BOE", "0x0a", "0"]], {}]]' \
    '{"layout-mode": 2, "supports-changing-layout-mode": true, "global-scale-required": true}'
  run display.set-mode extend
  [ "${status}" -eq 0 ]
  [ "$(<"${FAKE_APPLY_LOG}")" = '["(uua(iiduba(ssa{sv}))a{sv})", [7, 2, [[0, 0, 2.0, 0, true, [["HDMI-1", "3840x2160@60", {}]]], [3840, 0, 2.0, 0, false, [["eDP-1", "1920x1200@60", {}]]]], {"layout-mode": ["u", 2]}]]' ]
}

@test "display mode on GNOME reports missing tools, sessions, common sizes, and refused layouts" {
  use_fake_mutter
  use_platform ubuntu

  # One monitor needs no change.
  cat >"${FAKE_STATE}" <<'JSON'
[1, [[["eDP-1", "BOE", "0x0a", "0"], [["1920x1200@60", 1920, 1200, 60.0, 1.0, [1.0], {"is-preferred": true}]], {"is-builtin": true}]],
 [[0, 0, 1.0, 0, true, [["eDP-1", "BOE", "0x0a", "0"]], {}]], {"layout-mode": 1}]
JSON
  run display.set-mode
  [ "${status}" -eq 0 ]
  [ ! -e "${FAKE_APPLY_LOG}" ]

  # Monitors without a common size cannot be mirrored.
  cat >"${FAKE_STATE}" <<'JSON'
[1, [[["eDP-1", "BOE", "0x0a", "0"], [["1920x1200@60", 1920, 1200, 60.0, 1.0, [1.0], {"is-preferred": true}]], {"is-builtin": true}],
     [["DP-1", "DEL", "P2419H", "2"], [["1920x1080@60", 1920, 1080, 60.0, 1.0, [1.0], {"is-preferred": true}]], {}]],
 [[0, 0, 1.0, 0, true, [["eDP-1", "BOE", "0x0a", "0"]], {}], [1920, 0, 1.0, 0, false, [["DP-1", "DEL", "P2419H", "2"]], {}]],
 {"layout-mode": 1}]
JSON
  run --separate-stderr display.set-mode mirror
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'no resolution in common'* ]]
  [ ! -e "${FAKE_APPLY_LOG}" ]

  FAKE_APPLY_ERROR=1 run --separate-stderr display.set-mode extend
  [ "${status}" -eq 0 ]
  FAKE_APPLY_ERROR=1 run --separate-stderr display.set-mode mirror
  [ "${status}" -eq 69 ]

  write_two_monitors '[[0, 0, 1.0, 0, true, [["eDP-1", "BOE", "0x0a", "0"]], {}],
  [1920, 0, 2.0, 0, false, [["HDMI-1", "DEL", "U2720Q", "1"]], {}]]'
  FAKE_APPLY_ERROR=1 run --separate-stderr display.set-mode mirror
  [ "${status}" -eq 74 ]
  [[ "${stderr}" == *'Cannot apply the GNOME display configuration: invalid layout'* ]]

  FAKE_STATE_ERROR=1 run --separate-stderr display.set-mode mirror
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'run this in the GNOME session'* ]]

  # Without PyGObject, nothing is changed.
  printf 'raise ImportError("no gi")\n' >"${PYTHONPATH}/gi/__init__.py"
  run --separate-stderr display.set-mode mirror
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'PyGObject (python3-gi) is required'* ]]
  [ ! -e "${FAKE_APPLY_LOG}" ]
}
