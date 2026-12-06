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

### Run a byte-coded project

```bash
rubyte --load /path/of/the/byte-coded/project
```

## Load byte-coded project in your Ruby project

```ruby
require 'rubyte/core_ext'
Rubyte.load '/path/of/the/byte-coded/project/file'
```

or

```ruby
require 'rubyte/core_ext'
$LOAD_PATH.unshift('/path/of/the/byte-coded/project')
Rubyte.load 'byte-coded-file'
```

## Load byte-coded project in your Ruby project

```ruby
require 'rubyc/core_ext'
Rubyc.load '/path/of/the/byte-coded/project/file'
```

or

```ruby
require 'rubyc/core_ext'
$LOAD_PATH.unshift('/path/of/the/byte-coded/project')
Rubyc.load 'byte-coded-file'
```

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/RaoH37/rubyte.

## License

The gem is available as open source under the terms of the [MIT License](LICENSE).
