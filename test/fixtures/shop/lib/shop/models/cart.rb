# frozen_string_literal: true

require_relative 'product' if defined?(Shop)
require File.join(File.dirname(__FILE__), '..', 'concerns', 'priced')

module Shop
  class Cart
    def initialize = @items = []
    def <<(product) = @items << product
    def total = @items.sum(&:price)
  end
end

Shop.log << :cart
