# Rubyte

It's a tool for transforming a ruby project into a byte-coded version.

Rubyte allows you to generate a new version of your Ruby files and load them into other projects.

## Installation

Install the gem and add to the application's Gemfile by executing:

    $ bundle add rubyte

If bundler is not being used to manage dependencies, install the gem by executing:

    $ gem install rubyte

## Usage

After installation, Rubyte provides a `rubyte` executable to generate or run a byte-coded Ruby project.

```bash
Usage: rubyte v1.0.0 [options]
        --load PATH                  byte file to load
        --generate PATH              file or directory to compile
        --record-path PATH           directory to record compiled file
        --package-name NAME          package name
        --debug                      active debug mode
```

### Generate a byte-coded version of a Ruby project

```bash
rubyte --generate /path/of/the/project
```

#### What happens during generation

1. **Entry points** — the given file, or every `*.rb` file at the top level of the given directory.
2. **Dependency discovery** — each `require 'x'` (resolved from the project root) and `require_relative 'x'`
   (resolved from the current file) pointing to a file of the project is followed recursively, each file once.
   Requires of gems or of the standard library are left untouched.
3. **Rewriting** — these local requires become `require_pack 'path/from/project/root'`, so that they resolve
   against the package instead of the original sources.
4. **Compilation** — each file is compiled to YARV bytecode (`RubyVM::InstructionSequence`) and written as a
   `.rbyte` file, keeping the project tree.
5. **Packaging** — everything is written to `<record-path>/dist/<name>_<ruby x.y>_<rubyte x.y>/` (current
   directory by default, folder recreated on each run), along with a `package.info` file holding the Ruby
   version, the Rubyte version, the package name and a SHA256 checksum of all `.rbyte` files.

When loading a package, Rubyte checks this checksum and refuses to run bytecode built with another Ruby minor
version.

Limitations:

- only requires written with a literal string are detected; dynamic requires and `autoload` are not;
- files that are never required from an entry point are not included;
- bytecode hides the source code but is not encryption: it can still be disassembled.

### Run a byte-coded project

```bash
rubyte --load /path/of/the/byte-coded/project
```

## Load byte-coded project in your Ruby project

```ruby
require 'rubyte/core_ext'
Rubyte.load '/path/of/the/byte-coded/project'            # whole package
Rubyte.load '/path/of/the/byte-coded/project/file.rbyte' # single file
```

or, to resolve a file through `$LOAD_PATH` (like `require`):

```ruby
require 'rubyte/core_ext'
$LOAD_PATH.unshift('/path/of/the/byte-coded/project')
require_pack 'byte-coded-file'
```

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/RaoH37/rubyte.

## License

The gem is available as open source under the terms of the [MIT License](LICENSE).
