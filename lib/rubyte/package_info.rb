# frozen_string_literal: true

require 'openssl'

module Rubyte
  class PackageInfo
    FILE_NAME = 'package.info'
    DIGEST = 'SHA256'

    def self.build(package_name, package_path)
      Builder.new(package_name, package_path).generate
    end

    def self.read(package_path)
      info_h = Hash[File.read(package_path).each_line.map { |line| line.chomp.split(' = ', 2) }]
      new(info_h['ruby.version'], info_h['rubyte.version'], info_h['package.sum'])
    end

    def self.checksum(package_path)
      bytes = Dir[File.join(package_path, "**/*#{RUBYTE_EXTENSION}")].sort.map do |path|
        File.read(path)
      end

      "{#{DIGEST}}#{OpenSSL::Digest.new(DIGEST).hexdigest(bytes.join)}"
    end

    def self.verify!(package_path)
      expected = read(File.join(package_path, FILE_NAME)).package_sum
      actual = checksum(package_path)

      raise Error, "package checksum mismatch: #{package_path}" unless expected == actual
    end

    attr_reader :ruby_version, :rubyte_version, :package_sum

    def initialize(ruby_version, rubyte_version, package_sum)
      @ruby_version = ruby_version
      @rubyte_version = rubyte_version
      @package_sum = package_sum
    end

    class Builder
      def initialize(package_name, package_path)
        @package_name = package_name
        @package_path = package_path
      end

      def generate
        File.open(File.join(@package_path, FILE_NAME), 'w') do |file|
          file.write "ruby.version = #{RUBY_VERSION}\n"
          file.write "rubyte.version = #{Rubyte.version}\n"
          file.write "package.name = #{@package_name}\n"
          file.write "package.sum = #{PackageInfo.checksum(@package_path)}"
        end
      end
    end
  end
end
