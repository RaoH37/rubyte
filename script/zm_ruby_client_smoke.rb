# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path('../lib', __dir__)
# require 'rubyte'
require 'rubyte/core_ext'

path = '/home/maxime/dev/raoh/zm-ruby-client/lib'
package_path = Rubyte.generate(path, package_name: 'zm-ruby-client', record_dir_path: '/tmp')

$LOAD_PATH.unshift '/tmp/dist/zm-ruby-client_3.3.4_1.0.0'

Dir[File.join(package_path, '*.rbyte')].each do |rbyte_path|
  puts rbyte_path
  Rubyte.load rbyte_path
end

p Zm::Client::Cluster
