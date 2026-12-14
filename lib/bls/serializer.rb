# frozen_string_literal: true

module Bls
  class Serializer
    include ActiveModel::Serializers::JSON

    class_attribute :attribute_names, instance_writer: false
    self.attribute_names = []

    attr_reader :object

    def self.attributes(*names)
      self.attribute_names = names
    end

    def initialize(object)
      @object = object
    end

    def attributes
      attribute_names.to_h { |name| [name, nil] }
    end

    def read_attribute_for_serialization(name)
      object.public_send(name)
    end
  end
end
