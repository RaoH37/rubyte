# frozen_string_literal: true

require_relative 'test_helper'
require 'rubyte/core_ext'

class TestSingleLoader < Minitest::Test
  def test_load
    assert !defined?(Dog)

    ruby_file_path = File.expand_path('./fixtures/dog.rb', __dir__)
    package_path = Rubyte.generate(ruby_file_path)
    rbyte_path = File.join(package_path, 'dog.rbyte')
    assert Rubyte.load(rbyte_path)

    assert defined?(Dog)
  end
end
