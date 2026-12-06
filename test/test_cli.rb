# frozen_string_literal: true

require_relative 'test_helper'
require 'open3'
require 'rbconfig'

class TestCli < Minitest::Test
  ROOT_PATH = File.expand_path('..', __dir__)

  def run_cli(*args)
    Open3.capture3(RbConfig.ruby, File.join(ROOT_PATH, 'bin', 'rubyte'), *args, chdir: ROOT_PATH)
  end

  def test_without_options_shows_usage_and_exits_with_status_one
    out, err, status = run_cli

    assert_equal 1, status.exitstatus
    assert_empty out
    assert_includes err, 'Usage:'
  end

  def test_invalid_option_shows_usage_and_exits_with_status_one
    _, err, status = run_cli('--foo')

    assert_equal 1, status.exitstatus
    assert_includes err, 'invalid option: --foo'
    assert_includes err, 'Usage:'
    refute_includes err, 'OptionParser'
  end

  def test_missing_option_argument_exits_with_status_one
    _, err, status = run_cli('--load')

    assert_equal 1, status.exitstatus
    assert_includes err, 'missing argument: --load'
  end

  def test_unexpected_argument_exits_with_status_one
    _, err, status = run_cli('foo.rb')

    assert_equal 1, status.exitstatus
    assert_includes err, 'unexpected argument: foo.rb'
  end

  def test_load_and_generate_together_exits_with_status_one
    _, err, status = run_cli('--load', 'a', '--generate', 'b')

    assert_equal 1, status.exitstatus
    assert_includes err, 'cannot be used together'
  end

  def test_version
    out, _, status = run_cli('--version')

    assert_predicate status, :success?
    assert_includes out, Rubyte.version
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
    out, err, status = run_cli('--generate', tmp_path('missing.rb'), '--record-path', @tmp_dir)

    assert_equal 2, status.exitstatus
    assert_empty out
    assert_includes err, 'no such file or directory'
    refute_includes err, 'bin/rubyte'
  end

  def test_generate_with_debug_prints_only_package_path_on_stdout
    out, err, status = run_cli('--generate', fixture_path('dog.rb'), '--record-path', @tmp_dir, '--debug')

    assert_predicate status, :success?
    assert_equal 1, out.lines.size
    assert File.directory?(out.chomp)
    assert_includes err, 'DEBUG'
  end

  def test_load_error_in_package_exits_with_status_two
    write_file('src/a.rb', "require_relative 'b'\n")
    write_file('src/b.rb', '')
    package_path = generate(tmp_path('src', 'a.rb'))
    File.delete(File.join(package_path, 'b.rbyte'))

    _, err, status = run_cli('--load', File.join(package_path, 'a.rbyte'))

    assert_equal 2, status.exitstatus
    assert_includes err, 'LoadError: cannot load such file -- b'
    refute_includes err, 'kernel_require.rb'
  end

  def test_debug_shows_error_backtrace
    _, err, status = run_cli('--generate', tmp_path('missing.rb'), '--debug')

    assert_equal 2, status.exitstatus
    assert_includes err, 'bin/rubyte'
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
