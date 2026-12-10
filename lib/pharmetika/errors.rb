# frozen_string_literal: true

module Pharmetika
  class Error < StandardError; end

  class ConfigurationError < Error; end

  class AuthenticationError < Error; end

  class NetworkError < Error; end

  # Raised when an inbound webhook delivery fails authentication or is unparseable.
  class WebhookError < Error; end

  # Raised for any non-success HTTP response from the Pharmetika API.
  class APIError < Error
    attr_reader :status, :body

    def initialize(message, status: nil, body: nil)
      @status = status
      @body   = body
      super(message)
    end
  end

  # 400 (incl. duplicate group identifier)
  class BadRequestError < APIError; end
  # 403
  class ForbiddenError < APIError; end
  # 404
  class NotFoundError < APIError; end
  # 422
  class ValidationError < APIError; end
  # 409 (duplicate electronic_prescription_order_number)
  class DuplicateError < APIError; end
  # 429
  class RateLimitError < APIError; end
  # 502 (e.g. fill on a cancelled Rx; do NOT auto-retry)
  class BadGatewayError < APIError; end
  # 5xx
  class ServerError < APIError; end
end
