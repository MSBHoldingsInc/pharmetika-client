# frozen_string_literal: true

require 'faraday'
require 'json'
require 'pharmetika/errors'

module Pharmetika
  module Auth
    # Fetches and caches the Pharmetika M2M bearer token.
    #
    # The token endpoint lives at the host root (POST /api/auth/token) and
    # returns a token valid ~1 hour. We refresh a few minutes before expiry
    # (plus jitter so parallel processes don't refresh in lockstep), and the
    # connection invalidates the token on a 401 to force a refetch.
    class TokenManager
      SCOPES                 = [].freeze
      DEFAULT_TTL_SECONDS    = 3600
      REFRESH_BUFFER_SECONDS = 5 * 60
      REFRESH_JITTER_SECONDS = 30

      def initialize(configuration)
        @configuration = configuration
        @mutex         = Mutex.new
        @token         = nil
        @expires_at    = nil
      end

      def access_token
        @mutex.synchronize do
          fetch_new_token! if needs_refresh?
          @token
        end
      end

      def invalidate!
        @mutex.synchronize do
          @token      = nil
          @expires_at = nil
        end
      end

      private

      attr_reader :configuration

      def needs_refresh?
        return true if @token.nil? || @expires_at.nil?

        Time.now >= @expires_at
      end

      def fetch_new_token!
        response = post_token
        unless response.success?
          raise AuthenticationError,
                "Failed to fetch Pharmetika access token (status: #{response.status})"
        end

        store_token!(parse_body(response.body))
      rescue Faraday::TimeoutError, Faraday::ConnectionFailed => e
        raise NetworkError, "Network error reaching Pharmetika auth endpoint: #{e.message}"
      end

      def store_token!(body)
        token = body['access_token'] || body[:access_token]
        if token.nil? || token.to_s.empty?
          raise AuthenticationError, 'Pharmetika auth response did not include access_token'
        end

        ttl         = (body['expires_in'] || body[:expires_in] || DEFAULT_TTL_SECONDS).to_i
        @token      = token
        @expires_at = Time.now + ttl - REFRESH_BUFFER_SECONDS - rand(REFRESH_JITTER_SECONDS)
      end

      def post_token
        auth_connection.post(configuration.auth_url) do |req|
          req.headers['Content-Type'] = 'application/json'
          req.headers['Accept']       = 'application/json'
          req.body = JSON.generate(
            client_id: configuration.client_id,
            client_secret: configuration.client_secret,
            scopes: SCOPES
          )
        end
      end

      # Deliberately no Faraday logger here: the request body carries the
      # client_secret and the response carries the access_token.
      def auth_connection
        @auth_connection ||= Faraday.new do |conn|
          conn.options.timeout      = configuration.timeout
          conn.options.open_timeout = configuration.open_timeout
          conn.adapter Faraday.default_adapter
        end
      end

      def parse_body(body)
        return body if body.is_a?(Hash)

        JSON.parse(body.to_s)
      rescue JSON::ParserError
        {}
      end
    end
  end
end
