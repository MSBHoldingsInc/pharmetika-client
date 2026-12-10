# frozen_string_literal: true

RSpec.describe Pharmetika::Configuration do
  def build(**overrides)
    described_class.new(client_id: 'cid', client_secret: 'csecret', **overrides)
  end

  describe 'constants' do
    it 'points at the Pharmetika host and partner/auth paths' do
      expect(described_class::BASE_URL).to eq('https://partner-api.pharmetika.com')
      expect(described_class::PARTNER_PATH).to eq('/api/v9/partner_platform')
      expect(described_class::AUTH_PATH).to eq('/api/auth/token')
      expect(described_class::ENVIRONMENTS).to eq(%i[sandbox production])
    end
  end

  describe 'defaults' do
    subject(:config) { build }

    it { expect(config.client_id).to eq('cid') }
    it { expect(config.client_secret).to eq('csecret') }
    it { expect(config.environment).to eq(:sandbox) }
    it { expect(config.base_url).to eq('https://partner-api.pharmetika.com') }
    it { expect(config.timeout).to eq(30) }
    it { expect(config.open_timeout).to eq(10) }
    it { expect(config.brand_identifier).to be_nil }

    it 'builds partner_base from base_url + PARTNER_PATH' do
      expect(config.partner_base).to eq('https://partner-api.pharmetika.com/api/v9/partner_platform')
    end
  end

  describe 'overrides' do
    it 'stores brand_identifier and environment' do
      config = build(brand_identifier: 'brand-123', environment: :production)
      expect(config.brand_identifier).to eq('brand-123')
      expect(config.environment).to eq(:production)
    end

    it 'honors a base_url override in partner_base' do
      config = build(base_url: 'https://example.test')
      expect(config.partner_base).to eq('https://example.test/api/v9/partner_platform')
    end
  end

  describe 'validation' do
    it 'raises ConfigurationError when client_id is missing' do
      expect { build(client_id: nil) }.to raise_error(Pharmetika::ConfigurationError)
    end

    it 'raises ConfigurationError when client_secret is blank' do
      expect { build(client_secret: '') }.to raise_error(Pharmetika::ConfigurationError)
    end

    it 'raises ConfigurationError for an unknown environment' do
      expect { build(environment: :staging) }.to raise_error(Pharmetika::ConfigurationError, /environment/i)
    end
  end
end
