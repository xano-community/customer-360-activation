// Fetch a single customer profile by its customer_key.
query "profiles/{key}" verb=GET {
  api_group = "Customer360Activation"

  input {
    text key { description = "The customer_key to look up" }
  }

  stack {
    db.get "c360_profile" {
      field_name = "customer_key"
      field_value = $input.key
    } as $profile

    precondition ($profile != null) {
      error_type = "notfound"
      error = "No profile found for customer_key: " ~ $input.key
    }
  }

  response = $profile
  guid = "Wc5HsL2Frbqfu-IpEcbeyw0K76c"
}
