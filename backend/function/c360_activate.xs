function "c360_activate" {
  description = "Activate a customer profile by building an operational payload and (optionally) pushing it to a downstream target. Resolves the profile by id or customer_key, records a c360_activation row, and POSTs to endpoint_url when provided. If no endpoint_url is given the activation is recorded with status 'sent' and dispatch is left to the integrator."

  input {
    int profile_id? { description = "c360_profile row id to activate" }
    text customer_key? { description = "Resolve the profile by customer_key instead of id" }
    text target?="webhook" { description = "Downstream target type: postgres, webhook, or custom" }
    text endpoint_url? { description = "If provided, the payload is POSTed here" }
  }

  stack {
    var $profile { value = null }

    conditional {
      if ($input.profile_id != null) {
        db.get "c360_profile" {
          field_name = "id"
          field_value = $input.profile_id
        } as $by_id
        var.update $profile { value = $by_id }
      }
      else {
        db.get "c360_profile" {
          field_name = "customer_key"
          field_value = $input.customer_key
        } as $by_key
        var.update $profile { value = $by_key }
      }
    }

    precondition ($profile != null) {
      error_type = "notfound"
      error = "Profile not found for the supplied profile_id/customer_key"
    }

    var $payload {
      value = {
        customer_key: $profile.customer_key,
        email: ($profile|get:"email"),
        name: ($profile|get:"name"),
        traits: ($profile|get:"traits"),
        segments: ($profile|get:"segments"),
        ltv: ($profile|get:"ltv")
      }
    }

    var $status { value = "sent" }
    var $last_error { value = null }

    conditional {
      if (($input.endpoint_url != null) && ($input.endpoint_url != "")) {
        api.request {
          url = $input.endpoint_url
          method = "POST"
          headers = ["Content-Type: application/json"]
          params = $payload
        } as $resp

        conditional {
          if ($resp.response.status >= 200 && $resp.response.status < 300) {
            var.update $status { value = "sent" }
          }
          else {
            var.update $status { value = "failed" }
            var.update $last_error { value = ("HTTP " ~ ($resp.response.status|to_text) ~ ": " ~ ($resp.response.result|json_encode)) }
          }
        }
      }
    }

    db.add "c360_activation" {
      data = {
        profile_id: $profile.id,
        target: $input.target,
        payload: $payload,
        status: $status,
        sent_at: now,
        attempts: 1,
        last_error: $last_error
      }
    } as $activation
  }

  response = $activation
  guid = "GpJIxoI9W2j--fUKy8D14nW0DSw"
}
