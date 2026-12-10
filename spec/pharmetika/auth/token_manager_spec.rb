# frozen_string_literal: true

RSpec.describe Pharmetika::Auth::TokenManager do
  let(:config) { Pharmetika::Configuration.new(client_id: 'cid', client_secret: 'csecret') }
  let(:auth_url) { config.auth_url }

  subject(:manager) { described_class.new(config) }

  def stub_token(access_token: 'tok-abc', expires_in: 3600, status: 200, body: nil)
    stub_request(:post, auth_url).to_return(
      status: status,
      body: (body || { access_token: access_token, token_type: 'bearer', expires_in: expires_in }).to_json,
      headers: { 'Content-Type' => 'application/json' }
    )
  end

  it 'fetches and returns an access token' do
    stub_token(access_token: 'tok-xyz')
    expect(manager.access_token).to eq('tok-xyz')
  end

  it 'posts client_id, client_secret, and scopes as JSON' do
    stub_token
    manager.access_token
    expect(
      a_request(:post, auth_url).with(body: { client_id: 'cid', client_secret: 'csecret', scopes: [] }.to_json)
    ).to have_been_made.once
  end

  it 'caches the token across calls' do
    stub_token
    3.times { manager.access_token }
    expect(a_request(:post, auth_url)).to have_been_made.once
  end

  it 're-fetches after invalidate!' do
    stub_token
    manager.access_token
    manager.invalidate!
    manager.access_token
    expect(a_request(:post, auth_url)).to have_been_made.twice
  end

  it 'raises AuthenticationError on a non-success response' do
    stub_token(status: 401, body: { message: 'bad creds' })
    expect { manager.access_token }.to raise_error(Pharmetika::AuthenticationError)
  end

  it 'raises AuthenticationError when the response omits access_token' do
    stub_token(body: { token_type: 'bearer' })
    expect { manager.access_token }.to raise_error(Pharmetika::AuthenticationError)
  end

  it 'raises NetworkError on a timeout' do
    stub_request(:post, auth_url).to_timeout
    expect { manager.access_token }.to raise_error(Pharmetika::NetworkError)
  end

  it 'wraps any Faraday transport error as NetworkError' do
    stub_request(:post, auth_url).to_raise(Faraday::SSLError.new('ssl boom'))
    expect { manager.access_token }.to raise_error(Pharmetika::NetworkError)
  end
end
