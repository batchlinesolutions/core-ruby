# frozen_string_literal: true

RSpec.describe Bls::Core::Address do
  describe ".build_from_response" do
    it "assigns the street1" do
      data = { street1: "123 Main Street" }

      result = Bls::Core::Address.build_from_response(data)

      expect(result.street1).to eq("123 Main Street")
    end

    context "when the response has no address" do
      it "returns no address" do
        result = Bls::Core::Address.build_from_response(nil)

        expect(result).to be_blank
      end
    end
  end
end
