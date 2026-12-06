# frozen_string_literal: true

require_relative(
  '../concerns/priced'
)

module Shop
  Product = Struct.new(:name, :price) do
    include Priced
  end
end

Shop.log << :product
