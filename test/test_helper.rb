# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path('../lib', __dir__)
require 'rubyte'
require 'rubyte/builder'
require 'rubyte/loader'
require 'rubyte/core_ext'

require 'fileutils'
require 'pathname'
require 'stringio'
require 'tmpdir'
require 'minitest/autorun'

module RubyteTestHelper
  FIXTURES_PATH = File.expand_path('fixtures', __dir__)
  FIXTURE_CONSTANTS = %i[Dog Animal Ping Pong Cat Feline Standalone].freeze

  def setup
    super
    @tmp_dir = Dir.mktmpdir('rubyte-test')
    @original_load_path = $LOAD_PATH.dup
    @original_logger = Rubyte.logger
    @log_output = StringIO.new
    Rubyte.instance_variable_set(:@logger, Logger.new(@log_output))
    reset_loaded_state
  end

  def teardown
    reset_loaded_state
    Rubyte.instance_variable_set(:@logger, @original_logger)
    $LOAD_PATH.replace(@original_load_path)
    FileUtils.rm_rf(@tmp_dir)
    super
  end

  def fixture_path(*parts)
    File.join(FIXTURES_PATH, *parts)
  end

  def tmp_path(*parts)
    File.join(@tmp_dir, *parts)
  end

  def write_file(relative_path, content)
    tmp_path(relative_path).tap do |path|
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, content)
    end
  end

  def generate(input_path, **options)
    Rubyte.generate(input_path, record_dir_path: @tmp_dir, **options)
  end

  def entries(dir_path)
    Dir.children(dir_path).sort
  end

  def log_output
    @log_output.string
  end

  private

  def reset_loaded_state
    FIXTURE_CONSTANTS.each do |name|
      Object.send(:remove_const, name) if Object.const_defined?(name, false)
    end
    Rubyte.loaded_packs.clear
    Rubyte.pack_autoloads.clear
  end
end

Minitest::Test.include(RubyteTestHelper)
