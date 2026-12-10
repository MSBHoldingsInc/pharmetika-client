# frozen_string_literal: true

module ResourceHelpers
  PARTNER_BASE = "#{Pharmetika::Configuration::BASE_URL}#{Pharmetika::Configuration::PARTNER_PATH}".freeze
  AUTH_URL     = "#{Pharmetika::Configuration::BASE_URL}#{Pharmetika::Configuration::AUTH_PATH}".freeze

  def partner_base
    PARTNER_BASE
  end

  def auth_url
    AUTH_URL
  end

  def pharmetika_client(brand_identifier: nil)
    Pharmetika::Client.new(client_id: 'cid', client_secret: 'csecret', brand_identifier: brand_identifier)
  end

  def stub_pharmetika_auth
    stub_request(:post, AUTH_URL).to_return(
      status: 200,
      body: { access_token: 'tok', token_type: 'bearer', expires_in: 3600 }.to_json,
      headers: { 'Content-Type' => 'application/json' }
    )
  end

  def stub_pharmetika(method, path, status: 200, response_body: {})
    stub_request(method, "#{PARTNER_BASE}#{path}").to_return(
      status: status,
      body: response_body.is_a?(String) ? response_body : response_body.to_json,
      headers: { 'Content-Type' => 'application/json' }
    )
  end
end

RSpec.configure do |config|
  config.include ResourceHelpers
  config.before(:each, :api) { stub_pharmetika_auth }
end
