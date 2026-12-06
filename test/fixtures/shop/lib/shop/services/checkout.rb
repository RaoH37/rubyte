# frozen_string_literal: true

module Shop
  module Checkout
    def self.call(cart)
      require_relative 'receipt'
      Receipt.new(cart.total)
    end
  end
end

Shop.log << :checkout
