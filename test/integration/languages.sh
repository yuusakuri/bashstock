#!/usr/bin/env bash
# shellcheck disable=SC1091

set -euo pipefail

# Node.js, OpenCode, a JDK, Go, Rust, Ruby, and pipx, each installed twice in a
# disposable Ubuntu or Fedora container after docker-package.sh has installed
# curl, Python 3, and Git. Each part runs in its own subshell, as a separate
# script would, so that a variable or trap of one part does not reach another.
# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require container os=linux root
integration.load-library

# @description Install Node.js and OpenCode twice and run them.
check_node() (
version='16.20.2'
node.install "${version}" official
test "$(node --version)" = "v${version}"
node.install "${version}" official
test "$(node --version)" = "v${version}"
npm --version
corepack --version
pnpm --version
test "$(pnpm config get store-dir)" = "${HOME}/.pnpm-store"

# OpenCode installs from npm into the user's prefix and selects the binary for this CPU and C library.
opencode.install
opencode.install
[[ "$("${HOME}/.local/bin/opencode" --version)" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
)

# @description Install a JDK and Go twice and run them.
check_jdk_go() (
directory="$(mktemp -d)"
trap 'rm -rf -- "$directory"' EXIT

version="$(jdk.version.latest)"
[[ -n "${version}" ]]
jdk.install "${version}"
jdk.install "${version}"
[[ -x "${JAVA_HOME}/bin/java" && -x "${JAVA_HOME}/bin/javac" ]]
cat >"${directory}/Hello.java" <<'JAVA'
public class Hello {
  public static void main(String[] args) {
    System.out.println("jdk-ok");
  }
}
JAVA
"${JAVA_HOME}/bin/javac" "${directory}/Hello.java"
[[ "$("${JAVA_HOME}/bin/java" -cp "${directory}" Hello)" == jdk-ok ]]
printf 'JDK %s compiled and ran Java.\n' "${version}"

go.install
go.install
cat >"${directory}/hello.go" <<'GO'
package main
import "fmt"
func main() { fmt.Println("go-ok") }
GO
[[ "$(GO111MODULE=off go run "${directory}/hello.go")" == go-ok ]]
go version
)

# @description Install Rust twice and run them.
check_rust() (
directory="$(mktemp -d)"
trap 'rm -rf -- "$directory"' EXIT

rust.install
rust.install
rustc --version
cargo --version
cat >"${directory}/hello.rs" <<'RUST'
fn main() { println!("rust-ok"); }
RUST
rustc "${directory}/hello.rs" -o "${directory}/hello"
[[ "$("${directory}/hello")" == rust-ok ]]
[[ -x "${HOME}/.cargo/bin/rustc" ]]
[[ "$(bash -c 'source "$HOME/.bashrc"; command -v cargo')" == "${HOME}/.cargo/bin/cargo" ]]
)

# @description Install Ruby twice and run them.
check_ruby() (
version='3.4.5'
ruby.install "$version"
ruby.install "$version"
[[ "$(ruby -e 'print RUBY_VERSION')" == "$version" ]]
[[ "$(ruby -e 'puts 6 * 7')" == 42 ]]
gem --version
[[ "$(bash -c 'source "$HOME/.bashrc"; ruby -e "print RUBY_VERSION"')" == "$version" ]]
)

# @description Install pipx twice and run them.
check_pipx() (
source /etc/os-release
if [[ "$ID" == ubuntu && "$VERSION_ID" == 18.04 ]]; then
  # Ubuntu 18.04 has no pipx package, so only the official PyPI source can provide it.
  status=0
  python.pipx.install || status="$?"
  [[ "$status" -eq 69 ]]
  python.pipx.install '' official
  python.pipx.install '' official
  latest="$(python.pipx.versions official | tail -n 1)"
else
  python.pipx.install
  python.pipx.install
  latest="$(python.pipx.versions | tail -n 1)"
fi
printf 'pipx version: %s\n' "$latest"
installed="$(bash -c 'source "$HOME/.bashrc"; pipx --version')"
[[ "$latest" == "$installed" || "$latest" == "$installed"-* || "$latest" == *:"$installed"-* ]]
pipx list

# An application installed by pipx starts from the PATH that python.pipx.install configured.
bash -c 'source "$HOME/.bashrc"; pipx install pycowsay && pycowsay bashstock' | grep -F bashstock
)

printf '== %s\n' 'Node.js and OpenCode'
check_node
printf '== %s\n' 'a JDK and Go'
check_jdk_go
printf '== %s\n' 'Rust'
check_rust
printf '== %s\n' 'Ruby'
check_ruby
printf '== %s\n' 'pipx'
check_pipx
