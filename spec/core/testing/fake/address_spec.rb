# frozen_string_literal: true

require "bls/core/testing/fake"
require "bls/core/testing/fake/address"

RSpec.describe Bls::Core::Testing::Fake::Address do
  describe "#verify!" do
    it "returns a valid address" do
      address = Bls::Core::Testing::Fake::Address.new

      result = address.verify!

      expect(result).to be_valid
    end

    context "when the address was built as invalid" do
      it "returns an address that is not valid" do
        address = Bls::Core::Testing::Fake::Address.new(valid: false)

        result = address.verify!

        expect(result).not_to be_valid
      end
    end
  end

  context "when Bls::Core is stubbed with the fake" do
    it "defines the error raised when an address is not verified" do
      stub_const("Bls::Core", Bls::Core::Testing::Fake)

      expect { raise Bls::Core::AddressNotVerifiedError }.
        to raise_error(Bls::Core::AddressNotVerifiedError)
    end
  end
end
