# frozen_string_literal: true

require File.expand_path('../lib/shop/log', __dir__)

module Shop
  SETTINGS = { currency: 'EUR' }.freeze
end

Shop.log << :settings
