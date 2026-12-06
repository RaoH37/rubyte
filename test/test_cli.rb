# frozen_string_literal: true

require_relative 'test_helper'
require 'open3'
require 'rbconfig'

class TestCli < Minitest::Test
  ROOT_PATH = File.expand_path('..', __dir__)

  def run_cli(*args)
    Open3.capture3(RbConfig.ruby, File.join(ROOT_PATH, 'bin', 'rubyte'), *args, chdir: ROOT_PATH)
  end

  def test_without_options_exits_with_status_one
    _, _, status = run_cli

    assert_equal 1, status.exitstatus
  end

  def test_help_shows_version
    out, _, status = run_cli('--help')

    assert_predicate status, :success?
    assert_includes out, "v#{Rubyte.version}"
  end

  def test_generate_prints_package_path
    out, _, status = run_cli('--generate', fixture_path('dog.rb'), '--record-path', @tmp_dir,
                             '--package-name', 'cli_dog')
    package_path = out.lines.last.chomp

    assert_predicate status, :success?
    assert File.basename(package_path).start_with?('cli_dog_')
    assert File.file?(File.join(package_path, 'dog.rbyte'))
  end

  def test_generate_missing_path_exits_with_status_two
    out, _, status = run_cli('--generate', tmp_path('missing.rb'), '--record-path', @tmp_dir)

    assert_equal 2, status.exitstatus
    assert_includes out, 'no such file or directory'
  end

  def test_runs_from_another_directory
    out, _, status = Open3.capture3(RbConfig.ruby, File.join(ROOT_PATH, 'bin', 'rubyte'), '--help', chdir: @tmp_dir)

    assert_predicate status, :success?
    assert_includes out, "v#{Rubyte.version}"
  end

  def test_load_invalid_file_exits_with_status_two
    _, _, status = run_cli('--load', fixture_path('dog.rb'))

    assert_equal 2, status.exitstatus
  end

  def test_load_package
    package_path = generate(fixture_path('dog.rb'))
    _, err, status = run_cli('--load', package_path)

    assert_predicate status, :success?
    assert_empty err
  end
end
