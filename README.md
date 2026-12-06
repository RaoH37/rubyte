# Rubyte

It's a tool for transforming a ruby project into a byte-coded version.

Rubyte allows you to generate a new version of your Ruby files and load them into other projects.

## Requirements

Ruby >= 3.3.14. A package can only be loaded by the same Ruby minor version as the one that generated it.

## Installation

Install the gem and add to the application's Gemfile by executing:

    $ bundle add rubyte

If bundler is not being used to manage dependencies, install the gem by executing:

    $ gem install rubyte

## Usage

After installation, Rubyte provides a `rubyte` executable to generate or run a byte-coded Ruby project.

```bash
Usage: rubyte v1.0.0 [options]
        --load PATH                  load a .rbyte file or a package directory
        --generate PATH              compile a Ruby file or directory into a package
        --record-path PATH           directory where the package is written (default: current directory)
        --package-name NAME          package name (default: name of the compiled file or directory)
        --debug                      enable debug logging and show error backtraces
```

`--version` prints the version. `--generate` prints the package path on stdout; logs and errors go to stderr.
The exit status is `1` for a usage error and `2` when generation or loading fails.

### Generate a byte-coded version of a Ruby project

```bash
rubyte --generate /path/of/the/project
rubyte --generate app.rb --record-path /tmp --package-name myapp
# => /tmp/dist/myapp_3.3_1.0
```

#### What happens during generation

1. **Entry points** — the given file, or every `*.rb` file at the top level of the given directory.
2. **Dependency discovery** — the sources are parsed (Prism) and every `require`, `require_relative` and
   `autoload` call pointing to a file of the project is followed recursively, each file once:
   - `require 'x'` is resolved from the project root, then from its `lib/` directory;
   - `require_relative 'x'` is resolved from the current file;
   - `File.expand_path('x', __dir__)`, `File.expand_path('../x', __FILE__)` and `File.join(__dir__, 'x')`
     (or `File.dirname(__FILE__)`) are resolved like `require_relative`.

   Requires in comments or strings are ignored, and requires of gems or of the standard library are left
   untouched. Files outside the project root are stored under `__parent__/`.
3. **Rewriting** — these local calls become `require_pack 'path/from/project/root'` (or `autoload_pack`), so
   that they resolve against the package instead of the original sources.
4. **Compilation** — each file is compiled to YARV bytecode (`RubyVM::InstructionSequence`) and written as a
   `.rbyte` file, keeping the project tree.
5. **Packaging** — everything is written to `<record-path>/dist/<name>_<ruby x.y>_<rubyte x.y>/` (current
   directory by default, folder recreated on each run), along with a `package.info` file holding the Ruby
   version, the Rubyte version, the package name and a SHA256 checksum of all `.rbyte` files.

When loading a package, Rubyte checks this checksum and refuses to run bytecode built with another Ruby minor
version.

Limitations:

- only requires whose path is known at build time are detected (literal string or the `File` forms above);
  dynamic requires such as `require "lib/#{name}"` are left untouched;
- `__dir__` is `nil` and `__FILE__` is `"<compiled>"` in bytecode, so code using them for anything else than a
  detected require will not work;
- files that are never required from an entry point are not included;
- bytecode hides the source code but is not encryption: it can still be disassembled.

### Run a byte-coded project

```bash
rubyte --load /path/of/the/byte-coded/project
```

## Load byte-coded project in your Ruby project

```ruby
require 'rubyte/core_ext'
Rubyte.load '/path/of/the/byte-coded/project'                # whole package
Rubyte.load '/path/of/the/byte-coded/project/lib/file.rbyte' # one file and what it requires
```

- Loading a package directory verifies `package.info`, then evaluates every `.rbyte` file of the package in
  alphabetical order; each file runs only once, whatever the order of its requires.
- Loading a single file evaluates it and the files it requires; the package root (the closest parent holding
  `package.info`) is added to `$LOAD_PATH` so that its requires resolve.
- `Rubyte.load` returns `true` on success and `false` (with an error log) if the package is invalid.

To resolve a file through `$LOAD_PATH` (like `require`):

```ruby
require 'rubyte/core_ext'
$LOAD_PATH.unshift('/path/of/the/byte-coded/project')
require_pack 'lib/byte-coded-file'
```

Like `require`, `require_pack` returns `true` when the file is loaded, `false` when it was already loaded, and
raises `LoadError` when it cannot be found.

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/RaoH37/rubyte.

## License

The gem is available as open source under the terms of the [MIT License](LICENSE).
