# frozen_string_literal: true

RSpec.describe Pharmetika::Webhook::Event do
  let(:raw) do
    {
      '_event_hook_identifier' => '638b4158-161a-4fc2-af5a-75b52bc4257f',
      '_event_name' => nil,
      '_event_request_id' => 121_055_701,
      '_event_timestamp' => '2026-03-26T21:41:50Z',
      'event_data' => {
        'event' => 'prescription_transaction.workflow.status_update',
        'rx_number' => 6_112_628,
        'prescription_entry_identifier' => '019ce8f6-b598-f293-1b94-808618b4cda4',
        'medication_order_status' => { 'description' => 'Dispense Verified', 'workflow_status' => 'dispense_verified' },
        'medication_order_workflow_status' => 'dispense_verified',
        'clinic_identifier' => '37fd7236-fb13-48d5-93dc-df2a0f8fc1e2',
        'brand_identifier' => 'a7f147be-2073-4307-a8c4-5689ef20ddf9',
        'order_reference_id' => 'REORDER-20260401-77'
      }
    }
  end

  subject(:event) { described_class.new(raw) }

  it 'reads the event name from event_data.event' do
    expect(event.type).to eq('prescription_transaction.workflow.status_update')
  end

  it 'exposes envelope metadata' do
    expect(event.hook_identifier).to eq('638b4158-161a-4fc2-af5a-75b52bc4257f')
    expect(event.request_id).to eq(121_055_701)
    expect(event.timestamp).to eq('2026-03-26T21:41:50Z')
  end

  it 'exposes common event_data fields' do
    expect(event.rx_number).to eq(6_112_628)
    expect(event.prescription_entry_identifier).to eq('019ce8f6-b598-f293-1b94-808618b4cda4')
    expect(event.workflow_status).to eq('dispense_verified')
    expect(event.clinic_identifier).to eq('37fd7236-fb13-48d5-93dc-df2a0f8fc1e2')
    expect(event.brand_identifier).to eq('a7f147be-2073-4307-a8c4-5689ef20ddf9')
    expect(event.external_reference_id).to eq('REORDER-20260401-77')
  end

  it 'reads the workflow status from medication_order_status when the flat field is absent' do
    raw['event_data'].delete('medication_order_workflow_status')
    expect(event.workflow_status).to eq('dispense_verified')
  end

  it 'falls back to the bare field names' do
    flat = described_class.new(
      'event_data' => {
        'workflow_status' => 'filled',
        'external_reference_id' => 'rugiet-order-1'
      }
    )
    expect(flat.workflow_status).to eq('filled')
    expect(flat.external_reference_id).to eq('rugiet-order-1')
  end

  it 'indexes into event_data with []' do
    expect(event['medication_order_workflow_status']).to eq('dispense_verified')
    expect(event[:rx_number]).to eq(6_112_628)
  end

  it 'parses a raw JSON string' do
    parsed = described_class.new(JSON.generate(raw))
    expect(parsed.type).to eq('prescription_transaction.workflow.status_update')
    expect(parsed.rx_number).to eq(6_112_628)
  end

  it 'answers category predicates' do
    expect(event).to be_prescription_event
    expect(event).to be_workflow_status_update
    expect(event).not_to be_shipment_event
    expect(event).not_to be_message_event

    shipment = described_class.new('event_data' => { 'event' => 'shipment.delivered' })
    expect(shipment).to be_shipment_event
    expect(shipment).not_to be_prescription_event

    message = described_class.new('event_data' => { 'event' => 'script.message.received' })
    expect(message).to be_message_event
  end

  it 'is resilient to a missing event_data' do
    bare = described_class.new({})
    expect(bare.type).to be_nil
    expect(bare.rx_number).to be_nil
    expect(bare).not_to be_shipment_event
  end
end
