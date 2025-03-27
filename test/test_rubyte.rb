# frozen_string_literal: true

require_relative 'test_helper'

class TestRubyte < Minitest::Test
  def test_version_number
    refute_nil ::Rubyte.version
  end
end
