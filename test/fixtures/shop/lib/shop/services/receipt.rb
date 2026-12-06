# frozen_string_literal: true

module Shop
  Receipt = Struct.new(:total)
end

Shop.log << :receipt
