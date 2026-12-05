# frozen_string_literal: true

require_relative 'test_helper'
require 'rubyte/builder'

class TestSingleBuilder < Minitest::Test
  def test_call_return_string
    ruby_file_path = File.expand_path('./fixtures/dog.rb', __dir__)
    assert Rubyte::Builder.call(ruby_file_path).is_a?(String)
  end

  def test_package_name
    ruby_file_path = File.expand_path('./fixtures/dog.rb', __dir__)
    built_dir_path = Rubyte::Builder.call(ruby_file_path, package_name: 'dog')
    built_dir_name = File.basename(built_dir_path)
    built_dir_name_part = built_dir_name.split('_')

    assert built_dir_name.start_with?('dog')
    assert RUBY_VERSION.start_with?(built_dir_name_part[1])
    assert Rubyte.version.start_with?(built_dir_name_part[2])
  end

  def test_package_files
    ruby_file_path = File.expand_path('./fixtures/dog.rb', __dir__)
    built_dir_path = Rubyte::Builder.call(ruby_file_path, package_name: 'dog')
    paths = Dir[File.join(built_dir_path, '*')]
    assert paths.length == 3
    path_base_names = paths.map { |path| File.basename(path) }
    assert path_base_names.include?("dog#{Rubyte::RUBYTE_EXTENSION}")
    assert path_base_names.include?(Rubyte::PackageInfo::FILE_NAME)
  end

  def test_circular_requires
    ruby_file_path = File.expand_path('./fixtures/circular/ping.rb', __dir__)
    built_dir_path = Rubyte::Builder.call(ruby_file_path, package_name: 'ping')
    path_base_names = Dir[File.join(built_dir_path, '*')].map { |path| File.basename(path) }

    assert path_base_names.include?("ping#{Rubyte::RUBYTE_EXTENSION}")
    assert path_base_names.include?("pong#{Rubyte::RUBYTE_EXTENSION}")
  end

  # todo lancer un build sur un dossier
end
