# frozen_string_literal: true

require_relative '../log'

module Shop
  module Priced
    def price_label = format('%<price>.2f %<currency>s', price: price, currency: SETTINGS[:currency])
  end
end

Shop.log << :priced
