# frozen_string_literal: true

require_relative 'test_helper'

class TestBuilder < Minitest::Test
  def package_suffix
    [RUBY_VERSION, Rubyte.version].map { |version| version.split('.')[0, 2].join('.') }.join('_')
  end

  def test_generate_returns_package_path_in_record_dir
    package_path = generate(fixture_path('dog.rb'))

    assert_equal File.join(@tmp_dir, 'dist', "dog_#{package_suffix}"), package_path
    assert File.directory?(package_path)
  end

  def test_package_name_defaults_to_file_basename
    assert_equal "dog_#{package_suffix}", File.basename(generate(fixture_path('dog.rb')))
  end

  def test_package_name_defaults_to_directory_basename
    assert_equal "project_#{package_suffix}", File.basename(generate(fixture_path('project')))
  end

  def test_custom_package_name
    assert_equal "doggy_#{package_suffix}", File.basename(generate(fixture_path('dog.rb'), package_name: 'doggy'))
  end

  def test_file_input_includes_required_files
    package_path = generate(fixture_path('dog.rb'))

    assert_equal ['animal.rbyte', 'dog.rbyte', Rubyte::PackageInfo::FILE_NAME], entries(package_path)
  end

  def test_circular_requires
    package_path = generate(fixture_path('circular', 'ping.rb'))

    assert_equal ['package.info', 'ping.rbyte', 'pong.rbyte'], entries(package_path)
  end

  def test_directory_input_compiles_top_level_files_and_their_requires
    package_path = generate(fixture_path('project'))
    binaries = Dir[File.join(package_path, '**', '*.rbyte')].map { |path| path.delete_prefix("#{package_path}/") }

    assert_equal %w[cat.rbyte lib/models/feline.rbyte standalone.rbyte], binaries.sort
  end

  def test_binaries_do_not_contain_source
    package_path = generate(fixture_path('dog.rb'))
    binary = File.binread(File.join(package_path, 'dog.rbyte'))

    refute_includes binary, 'frozen_string_literal'
    refute_includes binary, 'require_relative'
    assert RubyVM::InstructionSequence.load_from_binary(binary)
  end

  def test_package_info_is_written
    package_path = generate(fixture_path('dog.rb'))
    info = Rubyte::PackageInfo.read(File.join(package_path, Rubyte::PackageInfo::FILE_NAME))

    assert_equal RUBY_VERSION, info.ruby_version
    assert_equal Rubyte.version, info.rubyte_version
    assert_equal Rubyte::PackageInfo.checksum(package_path), info.package_sum
  end

  def test_regenerate_replaces_previous_package
    package_path = generate(fixture_path('dog.rb'))
    stale_path = File.join(package_path, 'stale.rbyte')
    File.write(stale_path, '')

    assert_equal package_path, generate(fixture_path('dog.rb'))
    refute File.exist?(stale_path)
  end

  def test_missing_input_raises
    error = assert_raises(Rubyte::Error) { generate(tmp_path('missing.rb')) }

    assert_includes error.message, 'no such file or directory'
  end

  def test_record_dir_defaults_to_current_directory
    package_path = Dir.chdir(@tmp_dir) { Rubyte::Builder.call(fixture_path('dog.rb')) }

    assert_equal File.join(File.realpath(@tmp_dir), 'dist', "dog_#{package_suffix}"), File.realpath(package_path)
  end
end
