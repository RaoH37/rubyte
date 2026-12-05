# frozen_string_literal: true

require 'openssl'

module Rubyte
  class PackageInfo
    FILE_NAME = 'package.info'

    def self.build(package_name, package_path)
      Builder.new(package_name, package_path).generate
    end

    def self.read(package_path)
      info_h = Hash[File.read(package_path).each_line.map { |line| line.chomp.split(' = ') }]
      new(info_h['ruby.version'], info_h['rubyte.version'], info_h['package.sum'])
    end

    attr_reader :ruby_version, :rubyte_version, :package_sum

    def initialize(ruby_version, rubyte_version, package_sum)
      @ruby_version = ruby_version
      @rubyte_version = rubyte_version
      @package_sum = package_sum
    end

    class Builder
      DIGEST = 'SHA256'

      def initialize(package_name, package_path)
        @package_name = package_name
        @package_path = package_path
      end

      def generate
        File.open(File.join(@package_path, FILE_NAME), 'w') do |file|
          file.write "ruby.version = #{RUBY_VERSION}\n"
          file.write "rubyte.version = #{Rubyte.version}\n"
          file.write "package.name = #{@package_name}\n"
          file.write "package.sum = {#{DIGEST}}#{package_sum}"
        end
      end

      def package_sum
        bytes = Dir[File.join(@package_path, '**/*.rbyte')].sort.map do |path|
          File.read(path)
        end

        OpenSSL::Digest.new(DIGEST).hexdigest(bytes.join)
      end
    end
  end
end
