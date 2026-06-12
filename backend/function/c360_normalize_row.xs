function "c360_normalize_row" {
  description = "Map a raw warehouse row into the canonical customer profile shape using a column mapping. Optionally folds a list of extra columns into a traits object. Pure transform — no database writes."

  input {
    json row { description = "Raw warehouse row object (column name => value)" }
    json mapping { description = "Canonical field => source column name, e.g. {customer_key:\"CUSTOMER_ID\", email:\"EMAIL\", name:\"FULL_NAME\", ltv:\"LIFETIME_VALUE\", last_seen:\"LAST_SEEN_AT\"}" }
    json trait_columns? { description = "Array of source column names to fold into the traits object" }
  }

  stack {
    var $r { value = $input.row }
    var $m { value = $input.mapping }

    var $customer_key { value = ($r|get:($m|get:"customer_key")) }
    var $email { value = ($r|get:($m|get:"email")) }
    var $name { value = ($r|get:($m|get:"name")) }
    var $ltv { value = ($r|get:($m|get:"ltv")) }
    var $last_seen { value = ($r|get:($m|get:"last_seen")) }

    var $traits { value = {} }
    var $cols { value = (($input.trait_columns) ?? []) }
    foreach ($cols) {
      each as $col {
        var.update $traits { value = ($traits|set:$col:($r|get:$col)) }
      }
    }

    var $out {
      value = {
        customer_key: $customer_key,
        email: $email,
        name: $name,
        ltv: $ltv,
        last_seen: $last_seen,
        traits: $traits
      }
    }
  }

  response = $out

  test "plucks canonical fields and folds trait columns" {
    input = {
      row: {CUSTOMER_ID: "c1", EMAIL: "a@b.com", FULL_NAME: "Ann", LIFETIME_VALUE: 1500, LAST_SEEN_AT: 1705000000000, PLAN: "enterprise"},
      mapping: {customer_key: "CUSTOMER_ID", email: "EMAIL", name: "FULL_NAME", ltv: "LIFETIME_VALUE", last_seen: "LAST_SEEN_AT"},
      trait_columns: ["PLAN"]
    }
    expect.to_equal ($response.customer_key) { value = "c1" }
    expect.to_equal ($response.email) { value = "a@b.com" }
    expect.to_equal ($response.name) { value = "Ann" }
    expect.to_equal ($response.ltv) { value = 1500 }
    expect.to_equal ($response.traits.PLAN) { value = "enterprise" }
  }

  test "missing mapped columns yield null without throwing" {
    input = {
      row: {EMAIL: "noid@x.com"},
      mapping: {customer_key: "CUSTOMER_ID", email: "EMAIL", name: "FULL_NAME", ltv: "LIFETIME_VALUE", last_seen: "LAST_SEEN_AT"}
    }
    expect.to_be_null ($response.customer_key)
    expect.to_equal ($response.email) { value = "noid@x.com" }
  }
  guid = "CSo6OKEI_aZBGxvwgutcg4QQEb8"
}
