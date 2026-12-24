# frozen_string_literal: true

module Bls
  module Core
    class Address < Core::Object
      def self.build_from_response(data)
        return if data.nil?

        build(data)
      end

      def verify!
        response = client.post(path: verification_path, body: request_body)
        build_verified_address(response)
      end

      def valid?
        valid
      end

      protected

      def verification_path
        "#{api.base_url}/address/validate"
      end

      def request_body
        AddressSerializer.new(self).serializable_hash
      end

      def build_verified_address(response)
        if response.success?
          Address.build(response.data)
        else
          raise AddressNotVerifiedError.build(response)
        end
      end
    end
  end
end
