# frozen_string_literal: true

require 'faraday'
require 'json'
require 'pharmetika/errors'

module Pharmetika
  # HTTP transport for partner-platform resources. Prefixes every path with the
  # configured partner base, attaches the bearer token, maps error statuses to
  # typed errors, and retries once on a 401 after invalidating the token.
  class Connection
    JSON_CONTENT_TYPE = 'application/json'

    # Status -> error class. 401 is handled separately (AuthenticationError has
    # no status/body); any other 5xx without an explicit entry becomes ServerError.
    ERROR_CLASSES = {
      400 => BadRequestError,
      403 => ForbiddenError,
      404 => NotFoundError,
      409 => DuplicateError,
      422 => ValidationError,
      429 => RateLimitError,
      502 => BadGatewayError
    }.freeze

    attr_reader :configuration

    def initialize(configuration, token_manager)
      @configuration  = configuration
      @token_manager  = token_manager
      @faraday_mutex  = Mutex.new
    end

    def get(path, params = {})
      request(:get, path, params: params)
    end

    def post(path, body = {}, params: {})
      request(:post, path, params: params, body: body)
    end

    def put(path, body = {})
      request(:put, path, body: body)
    end

    def patch(path, body = {})
      request(:patch, path, body: body)
    end

    def delete(path, params = {})
      request(:delete, path, params: params)
    end

    # For endpoints that must be called without a token (validate_demo).
    def post_unauthenticated(path, body = {})
      response = faraday.post(full_url(path)) do |req|
        req.headers['Content-Type'] = JSON_CONTENT_TYPE
        req.headers['Accept']       = JSON_CONTENT_TYPE
        req.body = JSON.generate(body) if body && !body.empty?
      end
      handle_response(response, method: :post, path: path)
    rescue Faraday::Error => e
      raise NetworkError, "Network error talking to Pharmetika: #{e.message}"
    end

    private

    attr_reader :token_manager

    def request(method, path, params: nil, body: nil, retried: false)
      response = faraday.public_send(method) { |req| build_request(req, path, params, body) }

      if response.status == 401 && !retried
        token_manager.invalidate!
        return request(method, path, params: params, body: body, retried: true)
      end

      handle_response(response, method: method, path: path)
    rescue Faraday::Error => e
      raise NetworkError, "Network error talking to Pharmetika: #{e.message}"
    end

    def build_request(req, path, params, body)
      req.url full_url(path)
      req.headers['Authorization'] = "Bearer #{token_manager.access_token}"
      req.headers['Content-Type']  = JSON_CONTENT_TYPE
      req.headers['Accept']        = JSON_CONTENT_TYPE
      req.params.update(params) if params && !params.empty?
      req.body = JSON.generate(body) if body && !body.empty?
    end

    def full_url(path)
      "#{configuration.partner_base}#{path}"
    end

    def handle_response(response, method:, path:)
      parsed = parse_body(response.body)
      status = response.status
      # Coerce an empty 2xx body to {} so callers never get a surprise nil.
      return parsed.nil? ? {} : parsed if status.between?(200, 299)

      raise error_for(status, parsed, method, path)
    end

    def error_for(status, parsed, method, path)
      message = error_message(parsed, fallback: "Pharmetika API error (#{status}) on #{method.upcase} #{path}")
      return AuthenticationError.new(message) if status == 401

      klass = ERROR_CLASSES[status] || (ServerError if status.between?(500, 599)) || APIError
      klass.new(message, status: status, body: parsed)
    end

    def error_message(parsed, fallback:)
      return fallback unless parsed.is_a?(Hash)

      parsed['message'] || parsed['error'] || parsed['errors']&.to_s || fallback
    end

    def parse_body(body)
      return body if body.is_a?(Hash) || body.is_a?(Array)
      return nil if body.nil? || body.empty?

      JSON.parse(body)
    rescue JSON::ParserError
      body
    end

    def faraday
      @faraday_mutex.synchronize { @faraday ||= build_faraday }
    end

    def build_faraday
      Faraday.new do |conn|
        conn.options.timeout      = configuration.timeout
        conn.options.open_timeout = configuration.open_timeout
        attach_logger(conn) if configuration.logger
        conn.adapter Faraday.default_adapter
      end
    end

    def attach_logger(conn)
      conn.response :logger, configuration.logger, headers: true, bodies: false do |logger|
        logger.filter(/(Authorization:\s*)"?Bearer\s+[^"\s]+"?/i, '\1[REDACTED]')
      end
    end
  end
end
