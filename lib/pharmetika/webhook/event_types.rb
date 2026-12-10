# frozen_string_literal: true

module Pharmetika
  module Webhook
    # Pharmetika webhook event names. The event name arrives in the payload at
    # event_data.event (see Pharmetika::Webhook::Event#type).
    module EventTypes
      # Script messages (SureScripts-style NewRx etc. relayed by the pharmacy)
      SCRIPT_MESSAGE_RECEIVED = 'script.message.received'
      SCRIPT_MESSAGE_PREPARED = 'script.message.prepared'

      # Prescriptions
      PRESCRIPTION_NEW        = 'prescription.new_prescription'
      PRESCRIPTION_UPDATE     = 'prescription.prescription_update'
      PRESCRIPTION_ENTRY_UPDATE = 'prescription_entry.update'

      # Prescription transactions (fills) and their workflow status
      PRESCRIPTION_TRANSACTION_NEW    = 'prescription_transaction.new'
      PRESCRIPTION_TRANSACTION_UPDATE = 'prescription_transaction.update'
      PRESCRIPTION_TRANSACTION_WORKFLOW_STATUS_UPDATE =
        'prescription_transaction.workflow.status_update'
      PRESCRIPTION_TRANSACTION_WORKFLOW_STATUS_UPDATE_MULTIPLE =
        'prescription_transaction.workflow.status_update.multiple'

      # Shipments
      SHIPMENT_CREATE    = 'shipment.create'
      SHIPMENT_ACCEPTED  = 'shipment.accepted'
      SHIPMENT_DELIVERED = 'shipment.delivered'
      SHIPMENT_EXCEPTION = 'shipment.exception'
      SHIPMENT_VOID      = 'shipment.void'

      # Practitioner EPCS (controlled substances; not used for Rugiet peptides)
      PRACTITIONER_EPCS_REGISTERED            = 'practitioner.epcs_registered'
      PRACTITIONER_EPCS_VERIFICATION_REJECTED = 'practitioner.epcs_verification_rejected'

      ALL = [
        SCRIPT_MESSAGE_RECEIVED, SCRIPT_MESSAGE_PREPARED,
        PRESCRIPTION_NEW, PRESCRIPTION_UPDATE, PRESCRIPTION_ENTRY_UPDATE,
        PRESCRIPTION_TRANSACTION_NEW, PRESCRIPTION_TRANSACTION_UPDATE,
        PRESCRIPTION_TRANSACTION_WORKFLOW_STATUS_UPDATE,
        PRESCRIPTION_TRANSACTION_WORKFLOW_STATUS_UPDATE_MULTIPLE,
        SHIPMENT_CREATE, SHIPMENT_ACCEPTED, SHIPMENT_DELIVERED,
        SHIPMENT_EXCEPTION, SHIPMENT_VOID,
        PRACTITIONER_EPCS_REGISTERED, PRACTITIONER_EPCS_VERIFICATION_REJECTED
      ].freeze
    end
  end
end
