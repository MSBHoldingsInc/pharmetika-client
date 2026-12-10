# frozen_string_literal: true

RSpec.describe Pharmetika::Resources::Brands, :api do
  let(:client) { pharmetika_client }

  it 'list GETs /brands' do
    stub_pharmetika(:get, '/brands', response_body: { 'brands' => [{ 'brand_identifier' => 'b1' }] })
    expect(client.brands.list).to eq('brands' => [{ 'brand_identifier' => 'b1' }])
  end
end
