# frozen_string_literal: true

RSpec.describe 'Pharmetika errors' do
  it 'defines a base Error < StandardError' do
    expect(Pharmetika::Error.ancestors).to include(StandardError)
  end

  it 'defines ConfigurationError, AuthenticationError, and NetworkError under Error' do
    [Pharmetika::ConfigurationError, Pharmetika::AuthenticationError, Pharmetika::NetworkError].each do |klass|
      expect(klass.ancestors).to include(Pharmetika::Error)
    end
  end

  describe Pharmetika::APIError do
    it 'carries status and body' do
      error = described_class.new('boom', status: 409, body: { 'error' => 'dup' })
      expect(error.message).to eq('boom')
      expect(error.status).to eq(409)
      expect(error.body).to eq('error' => 'dup')
    end
  end

  it 'defines typed API subclasses including DuplicateError and BadGatewayError' do
    [
      Pharmetika::BadRequestError,
      Pharmetika::ForbiddenError,
      Pharmetika::NotFoundError,
      Pharmetika::ValidationError,
      Pharmetika::DuplicateError,
      Pharmetika::RateLimitError,
      Pharmetika::BadGatewayError,
      Pharmetika::ServerError
    ].each do |klass|
      expect(klass.ancestors).to include(Pharmetika::APIError)
    end
  end
end
