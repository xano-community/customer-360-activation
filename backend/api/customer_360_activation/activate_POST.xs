// Activate a customer profile: build an operational payload, optionally push it, and record the activation.
query "activate" verb=POST {
  api_group = "Customer360Activation"

  input {
    int profile_id? { description = "c360_profile row id to activate" }
    text customer_key? { description = "Resolve the profile by customer_key instead of id" }
    text target?="webhook" { description = "Downstream target type: postgres, webhook, or custom" }
    text endpoint_url? { description = "If provided, the payload is POSTed here" }
  }

  stack {
    function.run "c360_activate" {
      input = {profile_id: $input.profile_id, customer_key: $input.customer_key, target: $input.target, endpoint_url: $input.endpoint_url}
    } as $result
  }

  response = $result
  guid = "CvoA4sAww_s4GE0Rk6-GouFLrtg"
}
