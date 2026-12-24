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

  describe "#verify!" do
    it "posts to the address validation endpoint" do
      address = build(:address)
      stub_core_api_authentication
      stub_api_response response: build_response(body: build_address_response)
      client = build_stubbed_core_api_client
      allow(client).to receive(:post).and_call_original

      address.verify!

      expect(client).to have_received(:post).with(
        path: "https://core.batchlinesolutions.dev/api/address/validate",
        body: anything
      )
    end

    it "sends the address" do
      address = build(:address, street1: "1 Elm Street")
      stub_core_api_authentication
      stub_api_response response: build_response(body: build_address_response)
      client = build_stubbed_core_api_client
      allow(client).to receive(:post).and_call_original

      address.verify!

      expect(client).to have_received(:post).with(
        path: anything,
        body: hash_including(street1: "1 Elm Street")
      )
    end

    context "when CORE finds the address valid" do
      it "returns a valid address" do
        address = build(:address)
        body = build_address_response(valid: true)
        stub_core_api_authentication
        stub_api_response response: build_response(body: body)

        result = address.verify!

        expect(result).to be_valid
      end
    end

    context "when CORE finds the address invalid" do
      it "returns an address that is not valid" do
        address = build(:address)
        body = build_address_response(valid: false)
        stub_core_api_authentication
        stub_api_response response: build_response(body: body)

        result = address.verify!

        expect(result).not_to be_valid
      end
    end

    context "when the response is not successful" do
      it "raises an AddressNotVerifiedError" do
        address = build(:address)
        response = error_response(http_status_code: 400)
        stub_core_api_authentication
        stub_api_response response: response

        expect {
          address.verify!
        }.to raise_error(Bls::Core::AddressNotVerifiedError)
      end
    end
  end

  describe "#valid?" do
    context "when the address has not been verified" do
      it "is not valid" do
        address = build(:address)

        expect(address).not_to be_valid
      end
    end
  end
end
