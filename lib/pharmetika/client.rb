# frozen_string_literal: true

require 'pharmetika/version'
require 'pharmetika/errors'
require 'pharmetika/configuration'
require 'pharmetika/auth/token_manager'
require 'pharmetika/connection'
require 'pharmetika/resources/base'
require 'pharmetika/resources/medication_orders'
require 'pharmetika/resources/pharmacies'
require 'pharmetika/resources/brands'
require 'pharmetika/webhook/event_types'
require 'pharmetika/webhook/event'
require 'pharmetika/webhook/verifier'

module Pharmetika
  # Mutable settings collected by Pharmetika.configure before a client is built.
  Settings = Struct.new(
    :client_id, :client_secret, :brand_identifier, :environment,
    :base_url, :logger, :timeout, :open_timeout,
    keyword_init: true
  )

  # Guards memoization of the module-level client against concurrent access.
  @client_mutex = Mutex.new

  class << self
    # Pharmetika.configure { |c| c.client_id = ...; c.brand_identifier = ... }
    def configure
      @settings = Settings.new(environment: :sandbox)
      yield @settings if block_given?
      @client = nil
      @settings
    end

    def client
      raise ConfigurationError, 'Pharmetika is not configured. Call Pharmetika.configure first.' if @settings.nil?

      @client_mutex.synchronize { @client ||= Client.new(**settings_kwargs) }
    end

    def configuration
      client.configuration
    end

    def reset!
      @settings = nil
      @client   = nil
    end

    private

    def settings_kwargs
      # Drop unset optionals so Client defaults apply, but always pass the
      # required credentials (even when nil) so Configuration#validate! raises
      # a clear ConfigurationError rather than an ArgumentError.
      @settings.to_h.compact.merge(
        client_id: @settings.client_id,
        client_secret: @settings.client_secret
      )
    end
  end

  # Entry point for the Pharmetika Partner Platform API.
  class Client
    attr_reader :configuration, :connection

    def initialize(client_id:, client_secret:, brand_identifier: nil, environment: :sandbox,
                   base_url: nil, logger: nil, timeout: 30, open_timeout: 10)
      @configuration = Configuration.new(
        client_id: client_id,
        client_secret: client_secret,
        brand_identifier: brand_identifier,
        environment: environment,
        base_url: base_url,
        logger: logger,
        timeout: timeout,
        open_timeout: open_timeout
      )
      @token_manager = Auth::TokenManager.new(@configuration)
      @connection    = Connection.new(@configuration, @token_manager)
    end

    def medication_orders
      @medication_orders ||= Resources::MedicationOrders.new(connection)
    end

    def pharmacies
      @pharmacies ||= Resources::Pharmacies.new(connection)
    end

    def brands
      @brands ||= Resources::Brands.new(connection)
    end
  end
end
