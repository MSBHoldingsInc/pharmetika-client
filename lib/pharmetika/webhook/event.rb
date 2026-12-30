# frozen_string_literal: true

require 'json'
require 'pharmetika/webhook/event_types'

module Pharmetika
  module Webhook
    # Thin wrapper around a parsed webhook payload. The payload envelope carries
    # metadata (_event_* fields) and an event_data object with the event name and
    # business fields; #type and the field accessors read from event_data.
    class Event
      attr_reader :raw

      def initialize(raw)
        @raw = raw.is_a?(Hash) ? raw : JSON.parse(raw.to_s)
      end

      # Event name, e.g. "shipment.delivered".
      def type
        event_data['event']
      end

      # Envelope metadata
      def hook_identifier
        raw['_event_hook_identifier']
      end

      def request_id
        raw['_event_request_id']
      end

      def timestamp
        raw['_event_timestamp']
      end

      def event_data
        raw['event_data'] || {}
      end

      # Common event_data fields
      def rx_number
        event_data['rx_number']
      end

      def prescription_entry_identifier
        event_data['prescription_entry_identifier']
      end

      def workflow_status
        event_data['medication_order_workflow_status'] ||
          event_data.dig('medication_order_status', 'workflow_status') ||
          event_data['workflow_status']
      end

      def clinic_identifier
        event_data['clinic_identifier']
      end

      def brand_identifier
        event_data['brand_identifier']
      end

      def medication_order_identifier
        event_data['medication_order_identifier']
      end

      # Your fill reference, echoed back from request_fill's external_reference_identifier.
      def external_reference_id
        event_data['order_reference_id'] || event_data['external_reference_id']
      end

      # Index into event_data (where the business fields live).
      def [](key)
        event_data[key.to_s]
      end

      def shipment_event?
        type.to_s.start_with?('shipment.')
      end

      def prescription_event?
        type.to_s.start_with?('prescription')
      end

      def message_event?
        type.to_s.start_with?('script.message.')
      end

      def workflow_status_update?
        [
          EventTypes::PRESCRIPTION_TRANSACTION_WORKFLOW_STATUS_UPDATE,
          EventTypes::PRESCRIPTION_TRANSACTION_WORKFLOW_STATUS_UPDATE_MULTIPLE
        ].include?(type)
      end
    end
  end
end
