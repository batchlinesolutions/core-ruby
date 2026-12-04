# frozen_string_literal: true

RSpec.describe Bls::Core::Shipment do
  describe ".build_from_response" do
    it "assigns the shipment id as the id" do
      data = { shipment_id: "s-1", items: [] }

      result = Bls::Core::Shipment.build_from_response(data)

      expect(result.id).to eq("s-1")
    end

    it "assigns the item code" do
      data = { shipment_id: "s-1", items: [{ code: "MP0001", quantity: 1 }] }

      result = Bls::Core::Shipment.build_from_response(data)

      expect(result.items).to contain_exactly(have_attributes(code: "MP0001"))
    end
  end
end
