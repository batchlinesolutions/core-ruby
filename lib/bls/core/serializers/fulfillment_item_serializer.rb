# frozen_string_literal: true

module Bls
  module Core
    class FulfillmentItemSerializer < ActiveModel::Serializer
      attributes :reference_item_id, :code, :packaging_group, :quantity

      def serializable_hash(*)
        without_nil_values(super)
      end

      protected

      def without_nil_values(attributes)
        attributes.compact
      end
    end
  end
end
