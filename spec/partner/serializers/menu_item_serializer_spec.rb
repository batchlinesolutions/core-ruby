# frozen_string_literal: true

RSpec.describe Bls::Partner::MenuItemSerializer do
  describe "#as_json" do
    it "serializes the menu item's id, sku and name" do
      menu_item = build(:menu_item, id: "mi-1", sku: "MP0001",
                                    name: "Rosemary Maple Sea Salt")
      serializer = Bls::Partner::MenuItemSerializer.new(menu_item)

      result = serializer.as_json

      expect(result).to eq(id: "mi-1", sku: "MP0001",
                           name: "Rosemary Maple Sea Salt")
    end
  end
end
