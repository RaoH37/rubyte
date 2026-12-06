# frozen_string_literal: true

require 'logger'
require 'rubyte/version'

module Rubyte
  RUBY_EXTENSION = '.rb'
  RUBYTE_EXTENSION = '.rbyte'

  class Error < StandardError; end

  class << self
    def suffixes = ['.rbyte'].freeze

    def loaded_packs
      @loaded_packs ||= []
    end

    def pack_autoloads
      @pack_autoloads ||= Hash.new { |hash, feature| hash[feature] = [] }
    end

    def release_pack_autoloads(feature)
      pack_autoloads.delete(feature)&.each do |namespace, name|
        namespace.send(:remove_const, name) if namespace.autoload?(name, false)
      end
    end

    def load(input_path, load_path: nil)
      require_relative 'rubyte/loader' unless defined?(Rubyte::Loader)

      input_path = to_path(input_path)
      load_path = to_path(load_path) || Loader.default_load_path(input_path)
      logger.debug "load input_path=#{input_path} load_path=#{load_path}"

      $LOAD_PATH.unshift(load_path) unless $LOAD_PATH.include?(load_path)
      Loader.call(input_path)
      true
    rescue Error => e
      logger.error "input_path=#{input_path} error=#{e.message}"
      false
    end

    def generate(input_path, package_name: nil, record_dir_path: Dir.pwd)
      require_relative 'rubyte/builder' unless defined?(Rubyte::Builder)

      Builder.call(to_path(input_path), package_name: package_name, record_dir_path: to_path(record_dir_path))
    end

    def to_path(obj)
      obj.respond_to?(:to_path) ? obj.to_path : obj
    end

    def logger
      @logger ||= Logger.new($stdout).tap do |log|
        log.level = Logger::INFO
        log.formatter = proc do |severity, _datetime, _progname, msg|
          "#{severity} - #{msg}\n"
        end
      end
    end
  end
end
