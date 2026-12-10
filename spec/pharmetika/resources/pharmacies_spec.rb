# frozen_string_literal: true

RSpec.describe Pharmetika::Resources::Pharmacies, :api do
  let(:client) { pharmetika_client }

  it 'formulary GETs /pharmacy/{id}/formulary' do
    stub_pharmetika(:get, '/pharmacy/214/formulary', response_body: { 'items' => [] })
    expect(client.pharmacies.formulary(214)).to eq('items' => [])
  end

  it 'shipping_methods GETs /pharmacy/{id}/shipping_method' do
    stub_pharmetika(:get, '/pharmacy/214/shipping_method', response_body: { 'methods' => [] })
    expect(client.pharmacies.shipping_methods(214)).to eq('methods' => [])
  end
end
