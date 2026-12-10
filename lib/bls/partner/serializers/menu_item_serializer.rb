# frozen_string_literal: true

module Bls
  module Partner
    class MenuItemSerializer < ActiveModel::Serializer
      attributes :id, :sku, :name
    end
  end
end
