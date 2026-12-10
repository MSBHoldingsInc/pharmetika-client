# frozen_string_literal: true

require 'json'
require 'pharmetika/errors'
require 'pharmetika/webhook/event'

module Pharmetika
  module Webhook
    # Verifies inbound Pharmetika webhook deliveries.
    #
    # Pharmetika does NOT sign webhooks with an HMAC. Instead, when you register
    # a webhook you supply a `headers` object (e.g. {"X-Pharmetika-Token" => "<uuid>"})
    # and Pharmetika includes those exact headers on every delivery. Verification
    # is therefore a constant-time comparison of the received header value against
    # the value you registered and stored (Rails credentials / SSM).
    #
    # Use `construct_event` as the single entry point from a Rails controller:
    #
    #   event = Pharmetika::Webhook::Verifier.construct_event(
    #     payload:        request.raw_post,
    #     received_token: request.headers['X-Pharmetika-Token'],
    #     expected_token: Rails.application.credentials.dig(:pharmetika, :webhook_token)
    #   )
    #
    # Omit expected_token only if you enforce the header at another layer (e.g. a
    # gateway or Rack middleware). If verification fails, a WebhookError is raised.
    class Verifier
      class << self
        # Constant-time comparison of the received header against the registered value.
        def verify_header?(received:, expected:)
          return false if received.to_s.empty? || expected.to_s.empty?

          secure_compare?(received.to_s, expected.to_s)
        end

        def construct_event(payload:, received_token: nil, expected_token: nil)
          if expected_token && !verify_header?(received: received_token, expected: expected_token)
            raise WebhookError, 'Invalid Pharmetika webhook authentication header'
          end

          data = payload.is_a?(Hash) ? payload : JSON.parse(payload.to_s)
          Event.new(data)
        rescue JSON::ParserError => e
          raise WebhookError, "Webhook payload is not valid JSON: #{e.message}"
        end

        private

        # Constant-time comparison to avoid leaking the token via timing.
        def secure_compare?(left, right)
          return false if left.bytesize != right.bytesize

          bytes = left.unpack("C#{left.bytesize}")
          res = 0
          right.each_byte { |byte| res |= byte ^ bytes.shift }
          res.zero?
        end
      end
    end
  end
end
