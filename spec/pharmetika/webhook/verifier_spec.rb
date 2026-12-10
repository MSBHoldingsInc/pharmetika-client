# frozen_string_literal: true

RSpec.describe Pharmetika::Webhook::Verifier do
  let(:secret) { 'e5fcbbc9-d349-4164-811d-8d99397a9bb2' }
  let(:payload) do
    JSON.generate(
      '_event_hook_identifier' => '306a9c57-4a19-4a1e-a693-b95211654d50',
      'event_data' => { 'event' => 'script.message.received', 'rx_number' => 6_112_628 }
    )
  end

  describe '.verify_header?' do
    it 'is true when the received header matches the registered value' do
      expect(described_class.verify_header?(received: secret, expected: secret)).to be(true)
    end

    it 'is false when they differ' do
      expect(described_class.verify_header?(received: 'nope', expected: secret)).to be(false)
    end

    it 'is false when either side is blank' do
      expect(described_class.verify_header?(received: '', expected: secret)).to be(false)
      expect(described_class.verify_header?(received: secret, expected: nil)).to be(false)
    end
  end

  describe '.construct_event' do
    it 'returns a typed Event when the header matches' do
      event = described_class.construct_event(
        payload: payload, received_token: secret, expected_token: secret
      )
      expect(event).to be_a(Pharmetika::Webhook::Event)
      expect(event.type).to eq('script.message.received')
      expect(event.rx_number).to eq(6_112_628)
    end

    it 'raises WebhookError when the header does not match' do
      expect do
        described_class.construct_event(payload: payload, received_token: 'wrong', expected_token: secret)
      end.to raise_error(Pharmetika::WebhookError)
    end

    it 'skips header verification when no expected_token is configured' do
      event = described_class.construct_event(payload: payload)
      expect(event.type).to eq('script.message.received')
    end

    it 'accepts an already-parsed Hash payload' do
      event = described_class.construct_event(payload: JSON.parse(payload))
      expect(event.type).to eq('script.message.received')
    end

    it 'raises WebhookError on malformed JSON' do
      expect do
        described_class.construct_event(payload: 'not json{')
      end.to raise_error(Pharmetika::WebhookError, /not valid JSON/)
    end
  end
end
