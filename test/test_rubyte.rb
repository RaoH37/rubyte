# frozen_string_literal: true

require_relative 'test_helper'

class TestRubyte < Minitest::Test
  def test_version_matches_version_file
    expected = File.read(File.expand_path('../VERSION', __dir__)).strip

    assert_equal expected, Rubyte.version
    assert_equal Rubyte.version, Rubyte.gem_version
    assert_match(/\A\d+\.\d+\.\d+/, Rubyte.version)
  end

  def test_suffixes
    assert_equal [Rubyte::RUBYTE_EXTENSION], Rubyte.suffixes
  end

  def test_to_path_with_pathname
    assert_equal '/a/b', Rubyte.to_path(Pathname.new('/a/b'))
  end

  def test_to_path_with_string_and_nil
    assert_equal '/a/b', Rubyte.to_path('/a/b')
    assert_nil Rubyte.to_path(nil)
  end

  def test_generate_accepts_pathname
    package_path = Rubyte.generate(Pathname.new(fixture_path('dog.rb')), record_dir_path: Pathname.new(@tmp_dir))

    assert File.directory?(package_path)
    assert package_path.start_with?(@tmp_dir)
  end

  def test_load_adds_input_directory_to_load_path
    package_path = generate(fixture_path('dog.rb'))

    assert Rubyte.load(File.join(package_path, 'animal.rbyte'))
    assert_includes $LOAD_PATH, package_path
  end

  def test_load_uses_given_load_path
    package_path = generate(fixture_path('dog.rb'))

    assert Rubyte.load(File.join(package_path, 'animal.rbyte'), load_path: @tmp_dir)
    assert_includes $LOAD_PATH, @tmp_dir
    refute_includes $LOAD_PATH, package_path
  end

  def test_load_missing_path_returns_false_and_logs
    missing = tmp_path('missing.rbyte')

    refute Rubyte.load(missing)
    assert_includes log_output, "no such file #{missing}"
  end
end
