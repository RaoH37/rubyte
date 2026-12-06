# frozen_string_literal: true

module Rubyte
  VERSION = File.read(File.expand_path('../../VERSION', __dir__)).strip.freeze

  class << self
    def version
      VERSION
    end
    alias gem_version version
  end
end
