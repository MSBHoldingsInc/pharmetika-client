# frozen_string_literal: true

RSpec.describe Pharmetika::Connection do
  let(:config) { Pharmetika::Configuration.new(client_id: 'cid', client_secret: 'csecret') }
  let(:token_manager) { Pharmetika::Auth::TokenManager.new(config) }
  let(:base) { config.partner_base }

  subject(:connection) { described_class.new(config, token_manager) }

  before do
    stub_request(:post, config.auth_url).to_return(
      status: 200, body: { access_token: 'tok', expires_in: 3600 }.to_json,
      headers: { 'Content-Type' => 'application/json' }
    )
  end

  def stub_api(method, path, status: 200, response_body: {})
    stub_request(method, "#{base}#{path}").to_return(
      status: status,
      body: response_body.is_a?(String) ? response_body : response_body.to_json,
      headers: { 'Content-Type' => 'application/json' }
    )
  end

  it 'GETs under partner_base with a bearer token and returns parsed JSON' do
    stub_api(:get, '/brands', response_body: { 'brands' => [] })
    expect(connection.get('/brands')).to eq('brands' => [])
    expect(
      a_request(:get, "#{base}/brands").with(headers: { 'Authorization' => 'Bearer tok' })
    ).to have_been_made
  end

  it 'POSTs a JSON body' do
    stub_api(:post, '/medication_order/submit', response_body: { 'success' => true })
    connection.post('/medication_order/submit', { foo: 'bar' })
    expect(
      a_request(:post, "#{base}/medication_order/submit").with(body: { foo: 'bar' }.to_json)
    ).to have_been_made
  end

  it 'POSTs query params alongside the JSON body' do
    stub_api(:post, '/orders?flag=true')
    connection.post('/orders', { foo: 'bar' }, params: { flag: true })
    expect(
      a_request(:post, "#{base}/orders?flag=true").with(body: { foo: 'bar' }.to_json)
    ).to have_been_made
  end

  it 'keeps the query params and body when it retries a POST after a 401' do
    stub_request(:post, "#{base}/orders?flag=true").to_return(
      { status: 401, body: '{}' }, { status: 200, body: { ok: true }.to_json }
    )
    expect(connection.post('/orders', { foo: 'bar' }, params: { flag: true })).to eq('ok' => true)
    expect(
      a_request(:post, "#{base}/orders?flag=true").with(body: { foo: 'bar' }.to_json)
    ).to have_been_made.twice
  end

  it 'maps error statuses to typed errors' do
    {
      400 => Pharmetika::BadRequestError,
      403 => Pharmetika::ForbiddenError,
      404 => Pharmetika::NotFoundError,
      409 => Pharmetika::DuplicateError,
      422 => Pharmetika::ValidationError,
      429 => Pharmetika::RateLimitError,
      502 => Pharmetika::BadGatewayError,
      500 => Pharmetika::ServerError
    }.each do |status, klass|
      stub_api(:get, "/e#{status}", status: status, response_body: { 'message' => "err #{status}" })
      expect { connection.get("/e#{status}") }.to raise_error(klass)
    end
  end

  it 'includes status and body on the raised APIError' do
    stub_api(:get, '/dup', status: 409, response_body: { 'message' => 'dup' })
    connection.get('/dup')
  rescue Pharmetika::DuplicateError => e
    expect(e.status).to eq(409)
    expect(e.body).to eq('message' => 'dup')
  end

  it 'retries once on 401 then raises AuthenticationError' do
    stub_api(:get, '/secure', status: 401, response_body: { 'message' => 'nope' })
    expect { connection.get('/secure') }.to raise_error(Pharmetika::AuthenticationError)
    expect(a_request(:get, "#{base}/secure")).to have_been_made.twice
  end

  it 'does NOT auto-retry a 502' do
    stub_api(:get, '/gw', status: 502, response_body: { 'message' => 'bad gw' })
    expect { connection.get('/gw') }.to raise_error(Pharmetika::BadGatewayError)
    expect(a_request(:get, "#{base}/gw")).to have_been_made.once
  end

  it 'post_unauthenticated skips the token (no auth request made)' do
    WebMock.reset!
    stub_api(:post, '/medication_order/validate_demo', response_body: { 'success' => true })
    expect(connection.post_unauthenticated('/medication_order/validate_demo', { x: 1 })).to eq('success' => true)
    expect(a_request(:post, config.auth_url)).not_to have_been_made
  end

  it 'raises NetworkError on a timeout' do
    stub_request(:get, "#{base}/slow").to_timeout
    expect { connection.get('/slow') }.to raise_error(Pharmetika::NetworkError)
  end

  it 'wraps any Faraday transport error as NetworkError' do
    stub_request(:get, "#{base}/tls").to_raise(Faraday::SSLError.new('ssl boom'))
    expect { connection.get('/tls') }.to raise_error(Pharmetika::NetworkError)
  end

  it 'returns {} for a 2xx with an empty body' do
    stub_api(:post, '/noop', status: 200, response_body: '')
    expect(connection.post('/noop')).to eq({})
  end
end
