# frozen_string_literal: true

RSpec.describe Pharmetika::Resources::MedicationOrders, :api do
  let(:client) { pharmetika_client }

  it 'validate POSTs to /medication_order/validate' do
    stub_pharmetika(:post, '/medication_order/validate', response_body: { 'ok' => true })
    expect(client.medication_orders.validate({ a: 1 })).to eq('ok' => true)
    expect(
      a_request(:post, "#{partner_base}/medication_order/validate").with(body: { a: 1 }.to_json)
    ).to have_been_made
  end

  it 'validate_demo POSTs unauthenticated to /medication_order/validate_demo' do
    WebMock.reset!
    stub_pharmetika(:post, '/medication_order/validate_demo', response_body: { 'ok' => true })
    expect(client.medication_orders.validate_demo({ a: 1 })).to eq('ok' => true)
    expect(a_request(:post, auth_url)).not_to have_been_made
  end

  describe 'submit' do
    it 'POSTs to /medication_order/submit' do
      stub_pharmetika(:post, '/medication_order/submit', response_body: { 'success' => true })
      client.medication_orders.submit({ foo: 'bar' })
      expect(a_request(:post, "#{partner_base}/medication_order/submit")).to have_been_made
    end

    it 'injects the configured brand_identifier when the payload omits it' do
      c = pharmetika_client(brand_identifier: 'brand-123')
      stub_pharmetika(:post, '/medication_order/submit', response_body: {})
      c.medication_orders.submit({ foo: 'bar' })
      expect(
        a_request(:post, "#{partner_base}/medication_order/submit")
          .with(body: hash_including('brand_identifier' => 'brand-123', 'foo' => 'bar'))
      ).to have_been_made
    end

    it 'does not override a brand_identifier already in the payload' do
      c = pharmetika_client(brand_identifier: 'brand-123')
      stub_pharmetika(:post, '/medication_order/submit', response_body: {})
      c.medication_orders.submit({ brand_identifier: 'explicit', foo: 'bar' })
      expect(
        a_request(:post, "#{partner_base}/medication_order/submit")
          .with(body: hash_including('brand_identifier' => 'explicit'))
      ).to have_been_made
    end
  end

  # WebMock matches the full URL, so the unflagged stub fails if any query param is sent.
  %i[validate submit].each do |action|
    describe "#{action} is_pre_existing_prescription" do
      let(:path) { "/medication_order/#{action}" }
      let(:payload) { { order_details: { date_written: '2026-11-01T10:00:00Z' } } }

      it 'sends the flag as a query param and leaves the payload unchanged when true' do
        stub_pharmetika(:post, "#{path}?is_pre_existing_prescription=true")
        client.medication_orders.public_send(action, payload, is_pre_existing_prescription: true)
        expect(
          a_request(:post, "#{partner_base}#{path}?is_pre_existing_prescription=true").with(body: payload.to_json)
        ).to have_been_made
      end

      it 'sends no flag by default or when false' do
        stub_pharmetika(:post, path)
        client.medication_orders.public_send(action, payload)
        client.medication_orders.public_send(action, payload, is_pre_existing_prescription: false)
        expect(a_request(:post, "#{partner_base}#{path}").with(body: payload.to_json)).to have_been_made.twice
      end
    end
  end

  it 'still injects the brand_identifier on a pre-existing submit' do
    stub_pharmetika(:post, '/medication_order/submit?is_pre_existing_prescription=true')
    pharmetika_client(brand_identifier: 'brand-123')
      .medication_orders.submit({ foo: 'bar' }, is_pre_existing_prescription: true)
    expect(
      a_request(:post, "#{partner_base}/medication_order/submit?is_pre_existing_prescription=true")
        .with(body: { foo: 'bar', brand_identifier: 'brand-123' }.to_json)
    ).to have_been_made
  end

  it 'request_fill PUTs to /medication_order/id/{id}/request_fill' do
    stub_pharmetika(:put, '/medication_order/id/ord-1/request_fill', response_body: { 'summary' => {} })
    client.medication_orders.request_fill('ord-1', { order_items: [] })
    expect(a_request(:put, "#{partner_base}/medication_order/id/ord-1/request_fill")).to have_been_made
  end

  it 'request_fill_by_items PUTs to /medication_order/request_fill' do
    stub_pharmetika(:put, '/medication_order/request_fill', response_body: {})
    client.medication_orders.request_fill_by_items({ order_items: [] })
    expect(a_request(:put, "#{partner_base}/medication_order/request_fill")).to have_been_made
  end

  it 'cancel_prescription POSTs to the cancel/prescription path' do
    path = '/medication_order/entry/rx_number/6115010/cancel/prescription'
    stub_pharmetika(:post, path, response_body: {})
    client.medication_orders.cancel_prescription('rx_number', '6115010', { reason: 'x' })
    expect(a_request(:post, "#{partner_base}#{path}")).to have_been_made
  end

  it 'cancel_fill POSTs to the cancel/fill path' do
    path = '/medication_order/entry/rx_number/6115010/cancel/fill'
    stub_pharmetika(:post, path, response_body: {})
    client.medication_orders.cancel_fill('rx_number', '6115010')
    expect(a_request(:post, "#{partner_base}#{path}")).to have_been_made
  end
end
