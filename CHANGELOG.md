## [Unreleased]

### Added

- Recursive compilation of every project file reached through `require` / `require_relative`
- `package.info` file in each package, with Ruby and Rubyte versions, package name and a SHA256 checksum
- Loading of single `.rbyte` files, directories and packages (`Rubyte.load`, `rubyte --load`)
- Package checksum verification and Ruby minor version check before loading
- `--package-name`, `--record-path`, `--debug` and `--version` CLI options
- `autoload` support through `autoload_pack`
- Detection of `File.expand_path(..., __dir__)`, `File.expand_path(..., __FILE__)`, `File.join(__dir__, ...)`
  and `File.dirname(__FILE__)` requires
- Fallback to the project `lib/` directory when resolving `require`
- Files required from outside the project root are packaged under `__parent__/`

### Changed

- Project renamed to Rubyte
- Requires are detected by parsing the sources with Prism instead of a line regex: requires in comments or
  strings, similar method names, multiline calls and several requires on one line are handled correctly
- `require_pack` returns `true` / `false` like `require` and raises `LoadError` when the file is missing
- Loading a single file of a package resolves its requires from the package root
- The logger writes to stderr; `rubyte --generate` only prints the package path on stdout
- CLI usage errors print a message and the usage (exit status 1); generation or loading errors print a message
  on stderr (exit status 2), with the backtrace only in `--debug`
- Ruby >= 3.3.14 is required
- License changed from GPL-3.0 to MIT

### Fixed

- Infinite recursion on circular requires
- Binary load failures are reported as `Rubyte::Error`
- `LoadError` raised while loading a package is reported by the CLI instead of crashing it

## [0.1.0] - 2024-10-04

- Initial release
