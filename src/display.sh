#!/usr/bin/env bash
# @file display
# @brief Display arrangement.
# @description Displays are mirrored or extended through Core Graphics on macOS and through Mutter on GNOME.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Mirror or extend the displays of macOS through Core Graphics.
# @internal
# @arg $1 string mirror or extend.
_display.set-mode.darwin() {
  shell.command.require osascript || return "$?"
  # shellcheck disable=SC2016
  osascript -l JavaScript -e '
// Read count little-endian 32-bit values from an NSData through Base64.
function words(data, count) {
  var text = data.base64EncodedStringWithOptions(0).js.replace(/=+$/, "");
  var digits = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
  var bytes = [], values = [], buffer = 0, bits = 0, i = 0;
  for (i = 0; i < text.length; i++) {
    buffer = ((buffer << 6) | digits.indexOf(text[i])) & 0xffffff;
    bits += 6;
    if (bits >= 8) {
      bits -= 8;
      bytes.push((buffer >> bits) & 255);
    }
  }
  for (i = 0; i < count; i++) {
    values.push((bytes[4 * i] | bytes[4 * i + 1] << 8 | bytes[4 * i + 2] << 16 | bytes[4 * i + 3] << 24) >>> 0);
  }
  return values;
}

// The external display with the largest screen is the source of a mirror, so
// it keeps its own resolution and the built-in display is scaled to it.
function mirrorSource(ids, main) {
  var source = main, area = -1, size = null, i = 0;
  for (i = 0; i < ids.length; i++) {
    if ($.CGDisplayIsBuiltin(ids[i])) continue;
    size = $.CGDisplayScreenSize(ids[i]);
    if (size.width * size.height > area) {
      source = ids[i];
      area = size.width * size.height;
    }
  }
  return source;
}

// 4 is kDisplayModeDefaultFlag, the mode that macOS chooses for the display.
function defaultMode(id) {
  var modes = $.CGDisplayCopyAllDisplayModes(id, $()), mode = null, i = 0;
  for (i = 0; i < modes.count; i++) {
    mode = modes.objectAtIndex(i);
    if (($.CGDisplayModeGetIOFlags(mode) & 4) && $.CGDisplayModeIsUsableForDesktopGUI(mode)) return mode;
  }
  return null;
}

function run(argv) {
  ObjC.import("CoreGraphics");
  // Ref() holds one value, so Core Graphics writes the display IDs into buffers of a fixed size.
  ObjC.bindFunction("CGGetOnlineDisplayList", ["int", ["unsigned int", "void *", "void *"]]);
  // The modes come back as an NSArray, which JavaScript can index.
  ObjC.bindFunction("CGDisplayCopyAllDisplayModes", ["id", ["unsigned int", "id"]]);
  var max = 32, buffer = $.NSMutableData.dataWithLength(max * 4), found = $.NSMutableData.dataWithLength(4);
  var mirror = argv[0] === "mirror", main = $.CGMainDisplayID(), source = main;
  var ids = [], config = Ref(), changes = 0, status = 0, target = 0, mode = null, i = 0;
  status = $.CGGetOnlineDisplayList(max, buffer.mutableBytes, found.mutableBytes);
  if (status !== 0) throw new Error("Cannot list the displays: CGError " + status);
  ids = words(buffer, Math.min(words(found, 1)[0], max));
  if (mirror) source = mirrorSource(ids, main);
  status = $.CGBeginDisplayConfiguration(config);
  if (status !== 0) throw new Error("Cannot configure the displays: CGError " + status);
  // The source stops mirroring first, and every other display then mirrors it.
  ids.sort(function (a, b) { return (a === source ? 0 : 1) - (b === source ? 0 : 1); });
  for (i = 0; i < ids.length; i++) {
    target = mirror && ids[i] !== source ? source : 0;
    if ($.CGDisplayMirrorsDisplay(ids[i]) === target) continue;
    status = $.CGConfigureDisplayMirrorOfDisplay(config[0], ids[i], target);
    if (status !== 0) break;
    changes++;
  }
  // A source that mirrored another display keeps the lower resolution it was given, so it returns to its default mode.
  if (status === 0 && mirror && ids.length > 1 && !($.CGDisplayModeGetIOFlags($.CGDisplayCopyDisplayMode(source)) & 4)) {
    mode = defaultMode(source);
    if (mode !== null) {
      status = $.CGConfigureDisplayWithDisplayMode(config[0], source, mode, $());
      if (status === 0) changes++;
    }
  }
  if (status !== 0 || changes === 0) {
    $.CGCancelDisplayConfiguration(config[0]);
    if (status !== 0) throw new Error("Cannot change display mirroring: CGError " + status);
    return;
  }
  // 2 is kCGConfigurePermanently, the same scope as System Settings.
  status = $.CGCompleteDisplayConfiguration(config[0], 2);
  if (status !== 0) throw new Error("Cannot apply the display mode: CGError " + status);
}' "$1" >/dev/null
}

# @description Mirror or extend the monitors of GNOME through the Mutter display configuration.
# @internal
# @arg $1 string mirror or extend.
_display.set-mode.gnome() {
  python.run -c '
import sys

mode = sys.argv[1]
try:
    import gi
    gi.require_version("Gio", "2.0")
    from gi.repository import Gio, GLib
except (ImportError, ValueError):
    sys.stderr.write("PyGObject (python3-gi) is required to change the GNOME displays.\n")
    sys.exit(69)

NAME = "org.gnome.Mutter.DisplayConfig"
PATH = "/org/gnome/Mutter/DisplayConfig"


def call(bus, method, parameters):
    return bus.call_sync(NAME, PATH, NAME, method, parameters, None, Gio.DBusCallFlags.NONE, -1, None).unpack()


def chosen(modes, size=None):
    """Return the preferred mode, or the fastest mode of a size."""
    if size is None:
        for candidate in modes:
            if candidate[6].get("is-preferred"):
                return candidate
        size = (modes[0][1], modes[0][2])
    matches = [candidate for candidate in modes if (candidate[1], candidate[2]) == size]
    return max(matches, key=lambda candidate: (bool(candidate[6].get("is-preferred")), candidate[3]))


def shared_scale(candidates, wanted):
    """Return the wanted scale when every mode supports it, then 1.0, then the smallest common scale."""
    scales = None
    for candidate in candidates:
        scales = set(candidate[5]) if scales is None else scales & set(candidate[5])
    if wanted in scales:
        return wanted
    return 1.0 if 1.0 in scales or not scales else min(scales)


try:
    bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    serial, monitors, logical_monitors, properties = call(bus, "GetCurrentState", None)
except GLib.Error as error:
    sys.stderr.write("Cannot read the GNOME display configuration; run this in the GNOME session: %s\n" % error.message)
    sys.exit(69)

connectors = [monitor[0][0] for monitor in monitors]
groups = [sorted(spec[0] for spec in logical[5]) for logical in logical_monitors]
if len(connectors) < 2:
    sys.exit(0)
if mode == "mirror" and groups == [sorted(connectors)]:
    sys.exit(0)
if mode == "extend" and len(groups) == len(connectors) and all(len(group) == 1 for group in groups):
    sys.exit(0)

primary = None
for logical in logical_monitors:
    if logical[4] and logical[5]:
        primary = logical[5][0][0]
for monitor in monitors:
    if primary is None and monitor[2].get("is-builtin"):
        primary = monitor[0][0]
primary = primary or connectors[0]
# 1 lays the monitors out in logical pixels, 2 in physical pixels.
layout_mode = properties.get("layout-mode", 1)

if mode == "mirror":
    # Every monitor of one logical monitor shows the same size, so the largest common size is used.
    sizes = None
    for monitor in monitors:
        own = set((candidate[1], candidate[2]) for candidate in monitor[1])
        sizes = own if sizes is None else sizes & own
    if not sizes:
        sys.stderr.write("The displays have no resolution in common, so they cannot be mirrored.\n")
        sys.exit(69)
    size = max(sizes, key=lambda pair: pair[0] * pair[1])
    picks = [(monitor[0][0], chosen(monitor[1], size)) for monitor in monitors]
    scale = shared_scale([candidate for _, candidate in picks], dict(picks)[primary][4])
    layout = [(0, 0, scale, 0, True, [(connector, candidate[0], {}) for connector, candidate in picks])]
else:
    # The monitors stand side by side from the left, the primary monitor first.
    ordered = sorted(monitors, key=lambda monitor: monitor[0][0] != primary)
    picks = [(monitor[0][0], chosen(monitor[1])) for monitor in ordered]
    common = None
    if properties.get("global-scale-required"):
        # X11 needs one scale for every monitor.
        common = shared_scale([candidate for _, candidate in picks], dict(picks)[primary][4])
    layout, x = [], 0
    for connector, candidate in picks:
        scale = candidate[4] if common is None else common
        layout.append((x, 0, scale, 0, connector == primary, [(connector, candidate[0], {})]))
        x += int(round(candidate[1] / scale)) if layout_mode == 1 else candidate[1]

# The positions above follow the current layout mode, so Mutter is told to keep it.
options = {}
if properties.get("supports-changing-layout-mode"):
    options["layout-mode"] = GLib.Variant("u", layout_mode)

try:
    # 2 is the persistent method, which GNOME keeps after the next login.
    call(bus, "ApplyMonitorsConfig", GLib.Variant("(uua(iiduba(ssa{sv}))a{sv})", (serial, 2, layout, options)))
except GLib.Error as error:
    sys.stderr.write("Cannot apply the GNOME display configuration: %s\n" % error.message)
    sys.exit(74)
sys.stderr.write("GNOME asks whether to keep the new display settings; choose Keep Changes.\n")
' "$1"
}

# @description Mirror all displays or extend the desktop across them.
#
# On macOS, the configuration changes through Core Graphics with osascript, so
# no accessibility permission or System Settings window is needed. With mirror,
# the external display with the largest screen becomes the source and keeps its
# default resolution, and the built-in display shows the same image scaled; on
# a Mac without an external display, the main display is the source. On Ubuntu
# and Fedora, the GNOME monitor configuration changes through Mutter on the
# session bus, which needs PyGObject and the GNOME session. With mirror, every
# monitor shows the largest resolution they all support; with extend, each
# monitor uses its preferred mode and they stand side by side from the left,
# the primary monitor first; when GNOME needs one scale for all monitors, as on
# X11, they share the primary monitor's scale if every monitor supports it.
# The current layout mode, logical or physical pixels, is kept. GNOME then asks whether to keep the settings and
# restores the previous ones if nobody answers. Displays already in the
# requested mode stay unchanged, so a single display always succeeds.
#
# @arg $1 string Optional mode, mirror or extend. Defaults to mirror.
# @stderr On GNOME, a reminder to keep the new settings, or why they could not be changed.
# @exitcode 0 The displays are in the requested mode.
# @exitcode 64 The argument count is invalid or the mode is neither mirror nor extend.
# @exitcode 69 The system is not macOS, Ubuntu, or Fedora, a required tool is unavailable, the GNOME session cannot be reached, or the monitors have no common resolution.
# @exitcode 74 GNOME refused the new configuration.
# @exitcode other The status of osascript, which reports the Core Graphics error.
# @example
#   display.set-mode
#   display.set-mode extend
display.set-mode() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local mode="${1:-mirror}" platform=''
  if [[ "${mode}" != mirror && "${mode}" != extend ]]; then
    _console.write-error "Unknown display mode: ${mode} (use mirror or extend)"
    return 64
  fi
  _package.require-platform darwin ubuntu fedora || return "$?"
  platform="$(_package.platform)" || return "$?"
  if [[ "${platform}" == darwin ]]; then
    _display.set-mode.darwin "${mode}"
  else
    _display.set-mode.gnome "${mode}"
  fi
}
