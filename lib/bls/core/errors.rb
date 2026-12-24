# frozen_string_literal: true

module Bls
  module Core
    class AddressNotVerifiedError < ApiError; end

    class FulfillmentNotCancelledError < ApiError; end

    class FulfillmentNotCreatedError < ApiError; end
  end
end
