# frozen_string_literal: true

require 'pharmetika/errors'

module Pharmetika
  # Holds credentials and connection settings for a Pharmetika::Client.
  #
  # Pharmetika serves one host; sandbox vs production is distinguished by which
  # M2M credentials are configured. Partner endpoints live under PARTNER_PATH,
  # while the auth endpoint lives at the host root (AUTH_PATH).
  class Configuration
    BASE_URL     = 'https://partner-api.pharmetika.com'
    PARTNER_PATH = '/api/v9/partner_platform'
    AUTH_PATH    = '/api/auth/token'
    ENVIRONMENTS = %i[sandbox production].freeze

    attr_reader :client_id, :client_secret, :brand_identifier, :environment,
                :base_url, :logger, :timeout, :open_timeout

    def initialize(client_id:, client_secret:, brand_identifier: nil, environment: :sandbox,
                   base_url: nil, logger: nil, timeout: 30, open_timeout: 10)
      @client_id        = client_id
      @client_secret    = client_secret
      @brand_identifier = brand_identifier
      @environment      = environment
      @base_url         = base_url || BASE_URL
      @logger           = logger
      @timeout          = timeout
      @open_timeout     = open_timeout
      validate!
    end

    # Absolute base for partner resources: host + /api/v9/partner_platform.
    def partner_base
      "#{base_url}#{PARTNER_PATH}"
    end

    # Absolute URL for the M2M token endpoint (host root, not under PARTNER_PATH).
    def auth_url
      "#{base_url}#{AUTH_PATH}"
    end

    def sandbox?
      environment == :sandbox
    end

    private

    def validate!
      raise ConfigurationError, 'client_id is required'     if blank?(client_id)
      raise ConfigurationError, 'client_secret is required' if blank?(client_secret)
      return if ENVIRONMENTS.include?(environment)

      raise ConfigurationError, "Unknown environment: #{environment}. Use :sandbox or :production."
    end

    def blank?(value)
      value.nil? || value.to_s.strip.empty?
    end
  end
end
