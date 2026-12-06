# frozen_string_literal: true

require 'shop/log'
require 'shop/version'

module Shop
  autoload :Checkout, 'shop/services/checkout'

  %w[product cart].each { |name| Shop.log << :"plan_#{name}" }
end

require_relative 'shop/models/product'; require_relative 'shop/models/cart'
Shop.log << :shop
