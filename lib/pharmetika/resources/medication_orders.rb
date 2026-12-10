# frozen_string_literal: true

require 'pharmetika/resources/base'

module Pharmetika
  module Resources
    # Medication order lifecycle: validate, submit, request fills, and cancel.
    class MedicationOrders < Base
      BASE_PATH = '/medication_order'

      def validate(payload)
        connection.post("#{BASE_PATH}/validate", payload)
      end

      # Structure-only check. Intentionally unauthenticated (no token).
      def validate_demo(payload)
        connection.post_unauthenticated("#{BASE_PATH}/validate_demo", payload)
      end

      def submit(payload)
        connection.post("#{BASE_PATH}/submit", with_brand(payload))
      end

      # order id lives in the URL only; order_items in the body is optional.
      def request_fill(order_id, body = {})
        connection.put("#{BASE_PATH}/id/#{order_id}/request_fill", body)
      end

      # No order named: order_items is required by the API.
      def request_fill_by_items(body)
        connection.put("#{BASE_PATH}/request_fill", body)
      end

      def cancel_prescription(identifier_type, identifier, body = {})
        connection.post("#{BASE_PATH}/entry/#{identifier_type}/#{identifier}/cancel/prescription", body)
      end

      def cancel_fill(identifier_type, identifier, body = {})
        connection.post("#{BASE_PATH}/entry/#{identifier_type}/#{identifier}/cancel/fill", body)
      end

      private

      # Apply the configured brand_identifier unless the caller already set one.
      def with_brand(payload)
        brand = connection.configuration.brand_identifier
        return payload if brand.nil?
        return payload if payload.key?(:brand_identifier) || payload.key?('brand_identifier')

        payload.merge(brand_identifier: brand)
      end
    end
  end
end
