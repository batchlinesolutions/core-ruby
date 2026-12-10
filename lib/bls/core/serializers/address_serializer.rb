# frozen_string_literal: true

module Bls
  module Core
    class AddressSerializer < ActiveModel::Serializer
      attributes :name, :company, :street1, :street2, :city, :state, :zip,
                 :zip4, :country, :email, :phone, :delivery_notes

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
