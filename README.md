# pharmetika-client

Ruby client for the [Pharmetika Partner Platform API](https://partner-api.pharmetika.com) - medication order submit, fills, cancellations, formulary, and brands. Internal Rugiet gem, modeled on `md_integrations_client`.

## Installation

```ruby
gem 'pharmetika-client',
    git: 'https://github.com/MSBHoldingsInc/pharmetika-client',
    require: 'pharmetika/client'
```

## Configuration

```ruby
Pharmetika.configure do |c|
  c.client_id        = ENV.fetch('PHARMETIKA_CLIENT_ID')
  c.client_secret    = ENV.fetch('PHARMETIKA_CLIENT_SECRET')
  c.brand_identifier = ENV.fetch('PHARMETIKA_BRAND_IDENTIFIER') # staging brand for sandbox, live brand for production
  c.environment      = :sandbox # or :production
end

Pharmetika.client # memoized Pharmetika::Client
```

You can also build a client directly:

```ruby
client = Pharmetika::Client.new(
  client_id: '...', client_secret: '...', brand_identifier: '...', environment: :sandbox
)
```

- Pharmetika serves one host; `:sandbox` vs `:production` is distinguished by which credentials you configure.
- The M2M bearer token (`POST /api/auth/token`) is fetched, cached, and refreshed automatically, and re-fetched on a 401.
- The configured `brand_identifier` is applied as the top-level `brand_identifier` on every `submit` (a value already in the payload wins).

## Usage

> Request payloads and response shapes below are reproduced from Pharmetika's Partner Platform API guides (`https://partner-api.pharmetika.com/documentation`). Every method returns the parsed JSON body as a `Hash` (or `Array`); an empty `2xx` body comes back as `{}`. Keys are strings, as the API sends them.

### Brands and connected pharmacies

`brands.list` is the discovery call: it returns the brands available to your credentials and the pharmacies each one is connected to.

```ruby
Pharmetika.client.brands.list
# => {
#   "brands" => [
#     {
#       "brand_identifier" => "11111111-1111-1111-1111-111111111111",
#       "brand_name"       => "Your Brand Name",
#       "pharmacies" => [
#         { "pharmetika_pharmacy_id" => 214, "pharmacy_name" => "SandBox1 LLC", "ncpdp_ids" => ["77889900"] }
#       ]
#     }
#   ]
# }
```

Use `brand_identifier` at the root of the order payload, and `pharmetika_pharmacy_id` / `pharmacy_name` / an `ncpdp_id` in the `pharmacy` object.

### Pharmacy formulary and shipping methods

```ruby
Pharmetika.client.pharmacies.formulary(214)
# => [
#   {
#     "identifier"       => "b58d2576-41a0-401c-9606-7d10b468f2ae", # -> pharmacy_product_identifier
#     "description"      => "INSULIN LISPRO 100 UNIT/ML KWIKPEN",
#     "ndc"              => 2822201,
#     "unit_of_measure"  => "mL",
#     "requires_cold_pack_for_shipping" => true,
#     "data" => { "default_sigs" => ["take as instructed"], "allow_custom_quantities" => true }
#   }
# ]

Pharmetika.client.pharmacies.shipping_methods(214)
# => [
#   { "identifier" => "e79e9678-d8f9-4082-a8a1-b86cfe7d807c", "customer_description" => "Fedex Overnight",
#     "allow_cold_pack_items" => true, "method_type" => "mail", "price" => "0.00" }
# ]
```

Pick a `shipping_method.identifier` whose `allow_cold_pack_items` is `true` when the product's `requires_cold_pack_for_shipping` is `true`.

### Validate and submit a medication order

Build the order payload (see the full field list in the [getting-started guide](https://partner-api.pharmetika.com/documentation/0-getting-started)). The configured `brand_identifier` is injected into `submit` automatically, so you can omit it from the payload.

```ruby
payload = {
  pharmacy: { name: "SandBox1 LLC", ncpdp_id: "77889900", pharmetika_pharmacy_id: 214 },
  shipping_method: { identifier: "e79e9678-d8f9-4082-a8a1-b86cfe7d807c" },
  destination_address: { name: "John Doe", send_to_primary_address: true },
  patient: {
    name: { family: "Doe", given: ["John"] },
    date_of_birth: "1980-01-01",
    gender: "male",
    address: { line_1: "456 Patient Rd", city: "Springfield", state: "IL", postal_code: "62704", country: "US" },
    contact_information: { email: "john.doe@example.com", phone_primary: "+15559876599" }
  },
  prescriber: {
    identification: { NPI: "1234567893" },
    credential: "MD",
    name: { family: "Provider", given: ["Pat"] }
  },
  allergies: { no_known_allergies_indicator: true },
  diagnoses: { no_known_diagnoses_indicator: true },
  order_details: {
    date_written: "2026-03-02T10:00:00Z",
    medication_order_group_identifier: "019bdefc-c506-709e-9149-e88f476331ef" # UUIDv7, you generate this
  },
  medication_order: [
    {
      medication_order_entry_identifier: "019bdefd-a6e1-76f7-8438-c8cca346512b", # UUIDv7, you generate this
      instructions_for_use: "Inject as instructed.",
      medication: {
        description: "Insulin Lispro 100 Unit Milliliter Kwikpen",
        product_identification: { pharmacy_product_identifier: "b58d2576-41a0-401c-9606-7d10b468f2ae" }
      },
      quantity: { value: 3, unit_of_measure: "mL", days_supply: 30 },
      fills_authorized: 2,
      substitution_permitted: true
    }
  ]
}

# Structure-only check (unauthenticated, skips live DB lookups):
Pharmetika.client.medication_orders.validate_demo(payload)
# => { "success" => true, "data" => { ... normalized payload ... }, "warnings" => [] }

# Live check against brand/pharmacy/product/shipping config:
Pharmetika.client.medication_orders.validate(payload)

# Submit (brand_identifier injected from config):
Pharmetika.client.medication_orders.submit(payload)
# => {
#   "success" => true,
#   "medication_order_identifier" => "019bdefc-c506-709e-9149-e88f476331ef",
#   "data" => {
#     "medication_order" => [
#       { "medication_order_entry_identifier" => "019bdefd-a6e1-76f7-8438-c8cca346512b",
#         "prescription_entry_identifier"     => "019d2878-d490-7855-705e-e735bb2b30c8",
#         "rx_number" => nil }
#     ],
#     "patient_id" => 1628468, "patient_link_id" => 1532808, "prescriber_id" => 1397346054
#   }
# }
```

#### Pre-existing prescriptions

Pharmetika refuses an `order_details.date_written` older than 30 days. For a prescription written before it was moved to Pharmetika, keep the original `date_written` and pass `is_pre_existing_prescription: true`, with the same value on `validate` and `submit`:

```ruby
Pharmetika.client.medication_orders.validate(payload, is_pre_existing_prescription: true)
Pharmetika.client.medication_orders.submit(payload, is_pre_existing_prescription: true)
```

It defaults to `false` and is then left out of the request. Never pass it for a new order: the 30-day limit is a safety check. It does not apply to controlled substances, and `date_written` still can't be more than 90 days in the future. `request_fill` has no such parameter, because a fill sends no `date_written`.

The API's `validate_demo` endpoint accepts an optional `patient_status=new|existing` query parameter; the gem posts to the bare path, so that parameter is not currently exposed. `medication_order_group_identifier` and each `medication_order_entry_identifier` must be UUIDv7 and are generated by the caller, not this gem.

### Request a fill

When a patient reorders, do not re-submit the order. Request a fill against the existing prescription. The `medication_order_identifier` is the `medication_order_group_identifier` you sent on submit, and it lives in the URL only.

```ruby
Pharmetika.client.medication_orders.request_fill(
  "019bdefc-c506-709e-9149-e88f476331ef",
  {
    external_reference_identifier: "REORDER-20260401-77", # echoed back as order_reference_id in webhooks
    order_items: [{ rx_number: 6112628, quantity_requested: 3, days_supply: 30 }]
  }
)
# => {
#   "identifier" => "01980117-0719-7c85-f22c-38e230249f58",
#   "medication_order_identifier" => "019bdefc-c506-709e-9149-e88f476331ef",
#   "summary" => { "requested" => 1, "accepted" => 1 },
#   "items"   => [ { "rx_number" => 6112628, "quantity_requested" => 3, "days_supply" => 30 } ],
#   "messages" => [ { "type" => "success", "message" => "1 items have been submitted for fill processing." } ]
# }

# Omit order_items to fill the whole order at each prescription's default quantity:
Pharmetika.client.medication_orders.request_fill("019bdefc-c506-709e-9149-e88f476331ef")

# Fill by items only (no order id in the URL; order_items required):
Pharmetika.client.medication_orders.request_fill_by_items(
  { order_items: [{ rx_number: 6112628, quantity_requested: 3, days_supply: 30 }] }
)
```

Identify each prescription by exactly one of `rx_number` (preferred), `prescription_entry_identifier`, `medication_order_entry_identifier`, or `order_number`. All items in one request must belong to the same order.

### Cancel a prescription or fill

Look the prescription up by any supported identifier type: `prescription_entry_identifier` (preferred, always unique), `rx_number`, `medication_order_entry_identifier`, `platform_order_item_id`, `external_reference_id`, or `electronic_prescription_order_number`.

```ruby
# Cancel the prescription (also cancels active fills first when needed):
Pharmetika.client.medication_orders.cancel_prescription(
  "rx_number", "6112616", { reason: "Patient no longer needs the medication." }
)
# => {
#   "success" => true,
#   "messages" => [ { "message" => "Prescription successfully cancelled", "type" => "success" } ],
#   "data" => {
#     "prescription_entry_identifier" => "019ce8f6-b598-f293-1b94-808618b4cda4",
#     "rx_number" => 6112616, "cancel_result" => "prescription_cancelled", "fills" => []
#   }
# }

# Cancel only active fills, leaving the prescription in place:
Pharmetika.client.medication_orders.cancel_fill("rx_number", "6112616")
```

A `"success" => true` response does not always mean everything was cancelled (e.g. a dispense already in progress returns a warning-style success). Always inspect `data.cancel_result` and each `data.fills[].cancel_result`. A `400` can mean "valid request, but this cancellation could not be completed", and a `404` is a normal business response when no matching order is found for the identifier.

## Webhooks

Register your webhook endpoints in the [Partner Portal](https://partner-portal.pharmetika.com/webhooks) (or via the API). Pharmetika does not sign deliveries with an HMAC; instead you supply a `headers` object at registration (e.g. `{"X-Pharmetika-Token": "<uuid>"}`) and Pharmetika echoes those headers on every delivery. Verification is a constant-time comparison of the received header against the value you registered.

This gem provides the framework-agnostic pieces so each Rails app (bufo, onyx-be) only writes its own controller and business logic:

- `Pharmetika::Webhook::Verifier.construct_event` - authenticates the delivery and returns a typed event
- `Pharmetika::Webhook::Event` - wraps the payload (`#type`, `#rx_number`, `#workflow_status`, `#external_reference_id`, predicates)
- `Pharmetika::Webhook::EventTypes` - frozen event-name constants + `ALL`

```ruby
class PharmetikaWebhooksController < ApplicationController
  skip_before_action :verify_authenticity_token

  def create
    event = Pharmetika::Webhook::Verifier.construct_event(
      payload:        request.raw_post,
      received_token: request.headers['X-Pharmetika-Token'],
      expected_token: Rails.application.credentials.dig(:pharmetika, :webhook_token)
    )

    case event.type
    when Pharmetika::Webhook::EventTypes::PRESCRIPTION_TRANSACTION_WORKFLOW_STATUS_UPDATE
      PrescriptionWorkflowJob.perform_later(event.rx_number, event.workflow_status)
    when Pharmetika::Webhook::EventTypes::SHIPMENT_DELIVERED
      ShipmentDeliveredJob.perform_later(event.external_reference_id)
    end

    head :ok
  rescue Pharmetika::WebhookError
    head :unauthorized
  end
end
```

The event name arrives in the payload at `event_data.event`; `Event#type` reads it for you. Omit `expected_token` only if you authenticate the delivery at another layer (gateway / Rack middleware). Store the registered header value in that app's own credentials (bufo and onyx-be each hold their own).

## Errors

All non-success responses raise typed errors under `Pharmetika::Error`:

| Status | Error |
|--------|-------|
| 400 | `Pharmetika::BadRequestError` |
| 401 | `Pharmetika::AuthenticationError` (after one retry) |
| 403 | `Pharmetika::ForbiddenError` |
| 404 | `Pharmetika::NotFoundError` |
| 409 | `Pharmetika::DuplicateError` |
| 422 | `Pharmetika::ValidationError` |
| 429 | `Pharmetika::RateLimitError` |
| 502 | `Pharmetika::BadGatewayError` (not auto-retried; e.g. a fill on a cancelled Rx) |
| 5xx | `Pharmetika::ServerError` |

`APIError` subclasses carry `#status` and `#body`. Network failures raise `Pharmetika::NetworkError`. Inbound webhook authentication/parse failures raise `Pharmetika::WebhookError`.

## Development

```bash
bundle install
bundle exec rspec      # tests (WebMock)
bundle exec rubocop    # lint
```
