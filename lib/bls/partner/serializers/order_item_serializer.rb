# frozen_string_literal: true

module Bls
  module Partner
    class OrderItemSerializer < Serializer
      attributes :sku, :protein_sku, :quantity
    end
  end
end
