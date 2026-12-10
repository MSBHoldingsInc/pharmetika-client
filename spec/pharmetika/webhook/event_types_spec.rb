# frozen_string_literal: true

RSpec.describe Pharmetika::Webhook::EventTypes do
  it 'exposes the documented event-name constants' do
    expect(described_class::SCRIPT_MESSAGE_RECEIVED).to eq('script.message.received')
    expect(described_class::PRESCRIPTION_TRANSACTION_WORKFLOW_STATUS_UPDATE)
      .to eq('prescription_transaction.workflow.status_update')
    expect(described_class::SHIPMENT_DELIVERED).to eq('shipment.delivered')
    expect(described_class::PRACTITIONER_EPCS_REGISTERED).to eq('practitioner.epcs_registered')
  end

  it 'lists every known event in ALL without duplicates' do
    expect(described_class::ALL).to include(
      'script.message.received',
      'prescription.new_prescription',
      'prescription_transaction.workflow.status_update.multiple',
      'shipment.void'
    )
    expect(described_class::ALL).to eq(described_class::ALL.uniq)
    expect(described_class::ALL).to be_frozen
  end
end
