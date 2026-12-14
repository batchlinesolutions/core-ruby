# frozen_string_literal: true

RSpec.describe Bls::Core::Fulfillment do
  describe "#create!" do
    it "posts to the V2 fulfillments endpoint" do
      fulfillment = build(:fulfillment)
      body = build_fulfillment_response
      stub_core_api_authentication
      stub_api_response response: build_response(body: body,
                                                 http_status_code: 202)
      client = build_stubbed_core_api_client
      allow(client).to receive(:post).and_call_original

      fulfillment.create!(idempotency_key: "9b2f0c52")

      expect(client).to have_received(:post).with(
        path: "https://core.batchlinesolutions.dev/api/fulfillments",
        body: anything,
        headers: { "X-Idempotency-Key": "9b2f0c52" }
      )
    end

    it "assigns the fulfillment id as the id" do
      fulfillment = build(:fulfillment)
      body = build_fulfillment_response(fulfillment_id: "f-123")
      stub_core_api_authentication
      stub_api_response response: build_response(body: body,
                                                 http_status_code: 202)

      result = fulfillment.create!(idempotency_key: anything)

      expect(result.id).to eq("f-123")
    end

    it "marks the fulfillment as accepted" do
      fulfillment = build(:fulfillment)
      body = build_fulfillment_response
      stub_core_api_authentication
      stub_api_response response: build_response(body: body,
                                                 http_status_code: 202)

      result = fulfillment.create!(idempotency_key: anything)

      expect(result).to be_accepted
    end

    context "when the idempotency key is blank" do
      it "raises an ArgumentError" do
        fulfillment = build(:fulfillment)
        stub_core_api_authentication
        stub_api_response response: build_response(http_status_code: 202)

        expect {
          fulfillment.create!(idempotency_key: nil)
        }.to raise_error(ArgumentError)
      end
    end

    context "when the response is not successful" do
      it "raises a FulfillmentNotCreatedError" do
        fulfillment = build(:fulfillment)
        response = error_response(message: "Fulfillment Not Created",
                                  http_status_code: 400)
        stub_core_api_authentication
        stub_api_response response: response

        expect {
          fulfillment.create!(idempotency_key: anything)
        }.to raise_error(Bls::Core::FulfillmentNotCreatedError)
      end

      it "marks the fulfillment as invalid" do
        fulfillment = build(:fulfillment)
        response = error_response(message: "Fulfillment Not Created",
                                  http_status_code: 400)
        stub_core_api_authentication
        stub_api_response response: response

        expect {
          fulfillment.create!(idempotency_key: anything)
        }.to raise_error(Bls::Core::FulfillmentNotCreatedError).
          and change(fulfillment, :valid?).from(true).to(false)
      end
    end
  end

  describe "#to_h" do
    it "excludes the validation options" do
      fulfillment = Bls::Core::Fulfillment.new(skip_temperature_check: true,
                                               skip_address_validation: true,
                                               order_id: "1337")

      result = fulfillment.to_h

      expect(result).to eq(order_id: "1337")
    end
  end

  describe "#request_body" do
    it "assigns the order id" do
      fulfillment = build(:fulfillment, order_id: 1234)

      result = fulfillment.request_body

      expect(result[:order_id]).to eq("1234")
    end

    context "when the order id is nil" do
      it "excludes the order id" do
        fulfillment = build(:fulfillment, order_id: nil)

        result = fulfillment.request_body

        expect(result).not_to have_key(:order_id)
      end
    end

    it "assigns the zip" do
      fulfillment = build(:fulfillment, zip: "13610")

      result = fulfillment.request_body

      expect(result[:zip]).to eq("13610")
    end

    it "assigns the address delivery notes" do
      address = build(:address, delivery_notes: "Door code 1234")
      fulfillment = build(:fulfillment, address: address)

      result = fulfillment.request_body

      expect(result[:address]).to include(delivery_notes: "Door code 1234")
    end

    it "excludes blank values from the address" do
      address = build(:address, street2: "")
      fulfillment = build(:fulfillment, address: address)

      result = fulfillment.request_body

      expect(result[:address]).not_to have_key(:street2)
    end

    it "assigns the item code" do
      fulfillment_item = build(:fulfillment_item, code: "MP0001", quantity: 2)
      fulfillment = build(:fulfillment, items: [fulfillment_item])

      result = fulfillment.request_body

      expect(result[:items]).to eq([{ code: "MP0001", quantity: 2 }])
    end

    context "when an item has a reference item id and a packaging group" do
      it "assigns them with the item" do
        fulfillment_item = build(:fulfillment_item, reference_item_id: "ri-1",
                                                    packaging_group: "PG1")
        fulfillment = build(:fulfillment, items: [fulfillment_item])

        result = fulfillment.request_body

        expect(result[:items]).to contain_exactly(
          include(reference_item_id: "ri-1", packaging_group: "PG1")
        )
      end
    end

    it "assigns optional fulfillment attributes when provided" do
      fulfillment = build(:fulfillment, carrier: "FEDEX",
                                        packing_treatment: "STANDARD",
                                        customer_id: "c-1")

      result = fulfillment.request_body

      expect(result).to include(carrier: "FEDEX",
                                packing_treatment: "STANDARD",
                                customer_id: "c-1")
    end

    it "assigns the validation options" do
      fulfillment = Bls::Core::Fulfillment.new(skip_temperature_check: true)

      result = fulfillment.request_body

      expect(result[:validation_options]).
        to eq(skip_temperature_check: true, skip_address_validation: false)
    end

    context "when an attribute changes after the body was built" do
      it "assigns the updated value" do
        fulfillment = build(:fulfillment, zip: "13610")
        fulfillment.request_body
        fulfillment.zip = "90210"

        result = fulfillment.request_body

        expect(result[:zip]).to eq("90210")
      end
    end
  end

  describe ".retrieve" do
    it "requests the fulfillment by its id" do
      body = build_fulfillments_response[:content].first
      stub_core_api_authentication
      stub_api_response response: build_response(body: body)
      client = build_stubbed_core_api_client
      allow(client).to receive(:get).and_call_original

      Bls::Core::Fulfillment.retrieve("f-123")

      expect(client).to have_received(:get).with(
        path: "https://core.batchlinesolutions.dev/api/fulfillments/f-123"
      )
    end

    context "when the response is not successful" do
      it "raises a ResourceRetrievalError" do
        stub_core_api_authentication
        stub_api_response response: build_response(
          body: read_v2_error_response, http_status_code: 404
        )

        expect {
          Bls::Core::Fulfillment.retrieve("missing")
        }.to raise_error(Bls::ResourceRetrievalError)
      end
    end
  end

  describe ".retrieve_all" do
    it "requests the given page of fulfillments with the provided filters" do
      body = build_fulfillments_response
      stub_core_api_authentication
      stub_api_response response: build_response(body: body)
      client = build_stubbed_core_api_client
      allow(client).to receive(:get).and_call_original

      Bls::Core::Fulfillment.retrieve_all(page: 2, size: 50,
                                          delivery_date_from: "2024-02-13",
                                          delivery_date_to: "2024-02-14")

      expect(client).to have_received(:get).with(
        path: "https://core.batchlinesolutions.dev/api/fulfillments",
        params: { delivery_date_from: "2024-02-13",
                  delivery_date_to: "2024-02-14",
                  order_id: nil,
                  page: 2,
                  size: 50 }
      )
    end

    it "returns fulfillments built from the page content" do
      body = build_fulfillments_response
      stub_core_api_authentication
      stub_api_response response: build_response(body: body)

      result = Bls::Core::Fulfillment.retrieve_all(page: 0)

      expect(result.content.map(&:id)).to eq(["f-123"])
    end

    it "returns the total number of pages" do
      body = build_fulfillments_response
      body[:total_pages] = 3
      stub_core_api_authentication
      stub_api_response response: build_response(body: body)

      result = Bls::Core::Fulfillment.retrieve_all(page: 0)

      expect(result.total_pages).to eq(3)
    end

    it "returns the total number of fulfillments" do
      body = build_fulfillments_response
      body[:total_elements] = 41
      stub_core_api_authentication
      stub_api_response response: build_response(body: body)

      result = Bls::Core::Fulfillment.retrieve_all(page: 0)

      expect(result.total_elements).to eq(41)
    end

    context "when the response is not successful" do
      it "raises a ResourceRetrievalError" do
        stub_core_api_authentication
        stub_api_response response: build_response(
          body: read_v2_error_response, http_status_code: 500
        )

        expect {
          Bls::Core::Fulfillment.retrieve_all(page: 0)
        }.to raise_error(Bls::ResourceRetrievalError)
      end
    end
  end

  describe ".build_from_response" do
    it "assigns the fulfillment id as the id" do
      data = build_fulfillments_response[:content].first

      result = Bls::Core::Fulfillment.build_from_response(data)

      expect(result.id).to eq("f-123")
    end

    it "assigns the street1 of the address" do
      data = build_fulfillments_response[:content].first

      result = Bls::Core::Fulfillment.build_from_response(data)

      expect(result.address).to have_attributes(street1: "123 Main Street")
    end

    it "builds each shipment from the response" do
      data = build_fulfillments_response[:content].first
      shipment_data = data[:shipments].first
      allow(Bls::Core::Shipment).to receive(:build_from_response).
        and_call_original

      Bls::Core::Fulfillment.build_from_response(data)

      expect(Bls::Core::Shipment).to have_received(:build_from_response).
        with(shipment_data)
    end
  end

  describe "#accepted?" do
    it "is true when the status is INGESTED" do
      fulfillment = Bls::Core::Fulfillment.new(status: "INGESTED")

      expect(fulfillment).to be_accepted
    end

    it "is true when the status is PROCESSING" do
      fulfillment = Bls::Core::Fulfillment.new(status: "PROCESSING")

      expect(fulfillment).to be_accepted
    end

    it "is true when the status is PROCESSED" do
      fulfillment = Bls::Core::Fulfillment.new(status: "PROCESSED")

      expect(fulfillment).to be_accepted
    end

    it "is true when the status is COMPLETED" do
      fulfillment = Bls::Core::Fulfillment.new(status: "COMPLETED")

      expect(fulfillment).to be_accepted
    end

    it "is false when the status is CANCELLED" do
      fulfillment = Bls::Core::Fulfillment.new(status: "CANCELLED")

      expect(fulfillment).not_to be_accepted
    end
  end

  describe "#cancelled?" do
    it "is true when the status is CANCELLED" do
      fulfillment = Bls::Core::Fulfillment.new(status: "CANCELLED")

      expect(fulfillment).to be_cancelled
    end

    it "is false when the status is INGESTED" do
      fulfillment = Bls::Core::Fulfillment.new(status: "INGESTED")

      expect(fulfillment).not_to be_cancelled
    end
  end

  describe "#valid?" do
    it "is false when the status is ERROR" do
      fulfillment = Bls::Core::Fulfillment.new(status: "ERROR")

      expect(fulfillment).not_to be_valid
    end

    it "is true when the status is INGESTED" do
      fulfillment = Bls::Core::Fulfillment.new(status: "INGESTED")

      expect(fulfillment).to be_valid
    end
  end

  describe "#cancel!" do
    it "deletes the fulfillment by its id" do
      fulfillment = Bls::Core::Fulfillment.new(id: "f-123")
      stub_core_api_authentication
      stub_api_response response: build_response(body: nil,
                                                 http_status_code: 204)
      client = build_stubbed_core_api_client
      allow(client).to receive(:delete).and_call_original

      fulfillment.cancel!

      expect(client).to have_received(:delete).with(
        path: "https://core.batchlinesolutions.dev/api/fulfillments/f-123"
      )
    end

    it "cancels the fulfillment" do
      fulfillment = Bls::Core::Fulfillment.new(id: 1)
      stub_core_api_authentication
      stub_api_response response: build_response(body: nil,
                                                 http_status_code: 204)

      result = fulfillment.cancel!

      expect(result).to be_cancelled
    end

    context "when the response is not successful" do
      it "raises a FulfillmentNotCancelledError" do
        fulfillment = Bls::Core::Fulfillment.new(id: 1)
        response = error_response(message: "Fulfillment Not Found",
                                  http_status_code: 400)
        stub_core_api_authentication
        stub_api_response response: response

        expect {
          fulfillment.cancel!
        }.to raise_error(Bls::Core::FulfillmentNotCancelledError)
      end

      it "leaves the status unchanged" do
        fulfillment = Bls::Core::Fulfillment.new(id: 1, status: "PROCESSING")
        response = error_response(message: "Fulfillment Not Found",
                                  http_status_code: 400)
        stub_core_api_authentication
        stub_api_response response: response

        expect {
          fulfillment.cancel!
        }.to raise_error(Bls::Core::FulfillmentNotCancelledError).
          and not_change(fulfillment, :status)
      end
    end
  end
end
