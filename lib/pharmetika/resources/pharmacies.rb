# frozen_string_literal: true

require 'pharmetika/resources/base'

module Pharmetika
  module Resources
    class Pharmacies < Base
      BASE_PATH = '/pharmacy'

      def formulary(pharmacy_id)
        connection.get("#{BASE_PATH}/#{pharmacy_id}/formulary")
      end

      def shipping_methods(pharmacy_id)
        connection.get("#{BASE_PATH}/#{pharmacy_id}/shipping_method")
      end
    end
  end
end
