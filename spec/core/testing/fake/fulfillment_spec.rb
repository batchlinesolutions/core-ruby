# frozen_string_literal: true

require "bls/core/testing/fake"
require "bls/core/testing/fake/address"
require "bls/core/testing/fake/fulfillment_item"
require "bls/core/testing/fake/shipment"
require "bls/core/testing/fake/fulfillment"

RSpec.describe Bls::Core::Testing::Fake::Fulfillment do
  describe ".retrieve_all" do
    it "returns the totals of the listing" do
      result = Bls::Core::Testing::Fake::Fulfillment.retrieve_all(page: 0)

      expect(result).to have_attributes(total_pages: 1, total_elements: 1)
    end

    context "when filtering by delivery date" do
      it "assigns the delivery date from the filter" do
        result = Bls::Core::Testing::Fake::Fulfillment.retrieve_all(
          page: 0, delivery_date_from: "2024-02-13"
        )

        expect(result.content).
          to contain_exactly(have_attributes(delivery_date: "2024-02-13"))
      end
    end
  end

  describe "#create!" do
    it "assigns an id" do
      fulfillment = Bls::Core::Testing::Fake::Fulfillment.new(order_id: "o-1")

      result = fulfillment.create!(idempotency_key: "key-1")

      expect(result.id).to be_present
    end

    context "when the idempotency key is blank" do
      it "raises an ArgumentError" do
        fulfillment = Bls::Core::Testing::Fake::Fulfillment.new(order_id: "o-1")

        expect {
          fulfillment.create!(idempotency_key: nil)
        }.to raise_error(ArgumentError)
      end
    end
  end

  context "when Bls::Core is stubbed with the fake" do
    it "defines the error raised when a fulfillment is not created" do
      stub_const("Bls::Core", Bls::Core::Testing::Fake)

      expect { raise Bls::Core::FulfillmentNotCreatedError }.
        to raise_error(Bls::Core::FulfillmentNotCreatedError)
    end

    it "defines the error raised when a fulfillment is not cancelled" do
      stub_const("Bls::Core", Bls::Core::Testing::Fake)

      expect { raise Bls::Core::FulfillmentNotCancelledError }.
        to raise_error(Bls::Core::FulfillmentNotCancelledError)
    end

    it "builds a page of a listing" do
      stub_const("Bls::Core", Bls::Core::Testing::Fake)

      result = Bls::Core::Page.new(content: [], total_pages: 2,
                                   total_elements: 41)

      expect(result.total_elements).to eq(41)
    end
  end
end
