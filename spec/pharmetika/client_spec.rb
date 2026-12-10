# frozen_string_literal: true

RSpec.describe Pharmetika::Client, :api do
  it 'exposes memoized resource accessors' do
    client = pharmetika_client
    expect(client.medication_orders).to be_a(Pharmetika::Resources::MedicationOrders)
    expect(client.pharmacies).to be_a(Pharmetika::Resources::Pharmacies)
    expect(client.brands).to be_a(Pharmetika::Resources::Brands)
    expect(client.brands).to equal(client.brands)
  end

  it 'exposes its configuration' do
    client = pharmetika_client(brand_identifier: 'b-1')
    expect(client.configuration.brand_identifier).to eq('b-1')
  end

  describe 'module-level configure/client' do
    after { Pharmetika.reset! }

    it 'builds a client from Pharmetika.configure' do
      Pharmetika.configure do |c|
        c.client_id        = 'cid'
        c.client_secret    = 'csecret'
        c.brand_identifier = 'brand-9'
      end
      expect(Pharmetika.client).to be_a(Pharmetika::Client)
      expect(Pharmetika.configuration.brand_identifier).to eq('brand-9')
    end

    it 'memoizes the module-level client' do
      Pharmetika.configure do |c|
        c.client_id = 'cid'
        c.client_secret = 'csecret'
      end
      expect(Pharmetika.client).to equal(Pharmetika.client)
    end

    it 'raises ConfigurationError when used before configure' do
      Pharmetika.reset!
      expect { Pharmetika.client }.to raise_error(Pharmetika::ConfigurationError)
    end

    it 'raises ConfigurationError (not ArgumentError) when configured without client_id' do
      Pharmetika.configure { |c| c.client_secret = 'csecret' }
      expect { Pharmetika.client }.to raise_error(Pharmetika::ConfigurationError)
    end

    it 'returns a single memoized client under concurrent access' do
      Pharmetika.configure do |c|
        c.client_id     = 'cid'
        c.client_secret = 'csecret'
      end
      instances = Array.new(25) { Thread.new { Pharmetika.client } }.map(&:value)
      expect(instances.map(&:object_id).uniq.size).to eq(1)
    end
  end
end
