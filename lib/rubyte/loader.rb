# frozen_string_literal: true

require_relative 'package_info'

module Rubyte
  class Loader
    class << self
      def call(input_path)
        new(input_path).load
      end

      def default_load_path(input_path)
        return File.dirname(input_path) unless File.file?(input_path)

        package_root(File.dirname(File.expand_path(input_path))) || File.dirname(input_path)
      end

      private

      def package_root(dir)
        loop do
          return dir if File.file?(File.join(dir, PackageInfo::FILE_NAME))

          parent = File.dirname(dir)
          return if parent == dir

          dir = parent
        end
      end
    end

    def initialize(input_path)
      raise Error, "no such file #{input_path}" unless File.exist?(input_path)

      @input_path = input_path
    end

    def load
      if File.file?(@input_path)
        load_file(@input_path)
      elsif input_package?
        load_package
      else
        load_directory(@input_path)
      end
    end

    def input_package?
      File.directory?(@input_path) && File.file?(package_info_path)
    end

    private

    def package_info_path
      File.join(@input_path, PackageInfo::FILE_NAME)
    end

    def load_package
      check_ruby_version!
      PackageInfo.verify!(@input_path)
      $LOAD_PATH.unshift(@input_path) unless $LOAD_PATH.include?(@input_path)
      load_directory(@input_path, recursive: true)
    end

    def check_ruby_version!
      built_version = PackageInfo.read(package_info_path).ruby_version
      return if built_version.nil? || same_minor?(built_version, RUBY_VERSION)

      raise Error, "package built for ruby #{built_version}, running #{RUBY_VERSION}"
    end

    def same_minor?(left, right)
      left.split('.')[0, 2] == right.split('.')[0, 2]
    end

    def load_directory(dir, recursive: false)
      glob = recursive ? File.join(dir, '**', "*#{RUBYTE_EXTENSION}") : File.join(dir, "*#{RUBYTE_EXTENSION}")
      Dir[glob].sort.each { |path| load_file(path) }
    end

    def load_file(path)
      raise Error, "invalid file extension #{path}" unless File.extname(path) == RUBYTE_EXTENSION

      expanded_path = File.expand_path(path)
      return if Rubyte.loaded_packs.include?(expanded_path)

      eval_once(load_binary(IO.binread(path), path), expanded_path)
    end

    def eval_once(instruction_sequence, expanded_path)
      Rubyte.loaded_packs << expanded_path
      instruction_sequence.eval
    rescue StandardError, ScriptError
      Rubyte.loaded_packs.delete(expanded_path)
      raise
    end

    def load_binary(byte_code, path)
      RubyVM::InstructionSequence.load_from_binary byte_code
    rescue StandardError => e
      raise Error, "unable to load #{path}: #{e.message}"
    end
  end
end
