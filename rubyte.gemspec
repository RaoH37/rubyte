# frozen_string_literal: true

require_relative 'lib/rubyte/version'

Gem::Specification.new do |spec|
  spec.name = 'rubyte'
  spec.version = Rubyte.version
  spec.authors = ['Maxime Désécot']
  spec.email = ['maxime.desecot@gmail.com']

  spec.summary = 'Tool to generate or load byte-coded Ruby project'
  spec.description = 'Compiles a Ruby project into YARV bytecode packages and loads them back, ' \
                     'so the project can be shipped without its source code.'
  spec.homepage = 'https://github.com/RaoH37/rubyte'
  spec.license = 'MIT'

  spec.required_ruby_version = '>= 3.3.14'

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['changelog_uri'] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata['rubygems_mfa_required'] = 'true'

  spec.files = Dir.chdir(__dir__) do
    Dir['lib/**/*.rb', 'bin/rubyte', 'VERSION', 'LICENSE', 'README.md', 'CHANGELOG.md']
  end

  spec.bindir = 'bin'
  spec.executables = ['rubyte']
  spec.require_paths = ['lib']
end
