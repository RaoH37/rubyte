# frozen_string_literal: true

# require_relative 'vendor/never_loaded'
$LOAD_PATH.unshift File.expand_path('lib', __dir__)

require 'json'
require_relative 'config/settings'
require 'shop'

module Shop
  def self.report = "require_relative 'vendor/never_loaded' is only text"
end

Shop.log << :app
