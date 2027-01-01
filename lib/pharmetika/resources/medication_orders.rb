# frozen_string_literal: true

require 'pharmetika/resources/base'

module Pharmetika
  module Resources
    # Medication order lifecycle: validate, submit, request fills, and cancel.
    class MedicationOrders < Base
      BASE_PATH = '/medication_order'

      # Send the same is_pre_existing_prescription here as on submit.
      def validate(payload, is_pre_existing_prescription: false)
        connection.post("#{BASE_PATH}/validate", payload,
                        params: pre_existing_params(is_pre_existing_prescription))
      end

      # Structure-only check. Intentionally unauthenticated (no token).
      def validate_demo(payload)
        connection.post_unauthenticated("#{BASE_PATH}/validate_demo", payload)
      end

      # is_pre_existing_prescription lifts the API's 30-day limit on order_details.date_written. Only for a
      # prescription written before it was moved to Pharmetika, never for a new order.
      def submit(payload, is_pre_existing_prescription: false)
        connection.post("#{BASE_PATH}/submit", with_brand(payload),
                        params: pre_existing_params(is_pre_existing_prescription))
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

      # Left out when false (the API's default), so a new order's request carries no flag.
      def pre_existing_params(is_pre_existing_prescription)
        is_pre_existing_prescription ? { is_pre_existing_prescription: true } : {}
      end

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
