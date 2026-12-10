# frozen_string_literal: true

module Bls
  module Partner
    class RecipientSerializer < ActiveModel::Serializer
      attributes :name, :street1, :street2, :city, :state, :zip, :zip4,
                 :email, :phone, :delivery_instructions

      def serializable_hash(*)
        without_blank_values(super)
      end

      protected

      def without_blank_values(attributes)
        attributes.reject { |_name, value| value.blank? }
      end
    end
  end
end
