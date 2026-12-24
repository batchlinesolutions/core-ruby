# frozen_string_literal: true

module Bls
  module Core
    module Testing
      class Fake::Address < OpenStruct
        def verify!
          Fake::Address.new(valid: valid != false)
        end

        def valid?
          valid
        end
      end
    end
  end
end
