# frozen_string_literal: true

require_relative 'test_helper'
require 'rubyte/core_ext'
require 'tmpdir'

class TestSingleLoader < Minitest::Test
  def test_load
    Object.send(:remove_const, :Dog) if defined?(Dog)

    assert !defined?(Dog)

    ruby_file_path = File.expand_path('./fixtures/dog.rb', __dir__)
    package_path = Rubyte.generate(ruby_file_path)
    rbyte_path = File.join(package_path, 'dog.rbyte')
    assert Rubyte.load(rbyte_path)

    assert defined?(Dog)
  end

  def test_load_wrong_extension
    ruby_file_path = File.expand_path('./fixtures/dog.rb', __dir__)
    assert !Rubyte.load(ruby_file_path)
  end

  def test_load_corrupted_binary
    corrupted_path = File.join(Dir.mktmpdir, "corrupted#{Rubyte::RUBYTE_EXTENSION}")
    File.binwrite(corrupted_path, 'not a valid instruction sequence')

    assert !Rubyte.load(corrupted_path)
  end

  def test_load_package
    Object.send(:remove_const, :Dog) if defined?(Dog)

    assert !defined?(Dog)

    ruby_file_path = File.expand_path('./fixtures/dog.rb', __dir__)
    package_path = Rubyte.generate(ruby_file_path, package_name: 'dog')
    assert Rubyte.load(package_path)

    assert defined?(Dog)
  end

  def test_load_package_tampered
    ruby_file_path = File.expand_path('./fixtures/dog.rb', __dir__)
    package_path = Rubyte.generate(ruby_file_path, package_name: 'dog')
    rbyte_path = Dir[File.join(package_path, "*#{Rubyte::RUBYTE_EXTENSION}")].first
    File.binwrite(rbyte_path, "#{File.binread(rbyte_path)}tampered")

    assert !Rubyte.load(package_path)
  end

  def test_load_package_wrong_ruby_version
    package_path = Dir.mktmpdir
    info_path = File.join(package_path, Rubyte::PackageInfo::FILE_NAME)
    File.write(info_path, "ruby.version = 1.0.0\nrubyte.version = 0.0.0\npackage.sum = {SHA256}deadbeef")

    assert !Rubyte.load(package_path)
  end
end
