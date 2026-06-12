function "c360_segment" {
  description = "Compute rule-based segment membership for a customer from lifetime value, recency, and traits. Pure transform — no database writes. Returns { segments: [...] }."

  input {
    decimal ltv? { description = "Customer lifetime value" }
    timestamp last_seen? { description = "When the customer was last active" }
    json traits? { description = "Arbitrary trait object, e.g. {plan:\"enterprise\"}" }
    timestamp reference_time? { description = "Reference 'now' for recency math (defaults to current time)" }
    int at_risk_days?=30 { description = "Days of inactivity before a customer is flagged at_risk" }
  }

  stack {
    var $segments { value = [] }

    conditional {
      if ($input.ltv != null) {
        conditional {
          if ($input.ltv >= 1000) {
            var.update $segments { value = ($segments|push:"high_value") }
          }
          elseif ($input.ltv >= 250) {
            var.update $segments { value = ($segments|push:"mid_value") }
          }
          else {
            var.update $segments { value = ($segments|push:"low_value") }
          }
        }
      }
    }

    var $traits { value = (($input.traits) ?? {}) }
    var $plan { value = (($traits|get:"plan") ?? ($traits|get:"PLAN")) }
    conditional {
      if ($plan == "enterprise") {
        var.update $segments { value = ($segments|push:"vip") }
      }
    }

    var $ref { value = now }
    conditional {
      if ($input.reference_time != null) {
        var.update $ref { value = $input.reference_time }
      }
    }
    conditional {
      if ($input.last_seen != null) {
        // divide the day-delta to compare in days, avoiding 32-bit overflow on at_risk_days * 86400000
        var $idle_days { value = ((($ref - $input.last_seen)|to_decimal) / 86400000) }
        conditional {
          if ($idle_days > $input.at_risk_days) {
            var.update $segments { value = ($segments|push:"at_risk") }
          }
        }
      }
    }

    var $out { value = {segments: $segments, segment_count: ($segments|count)} }
  }

  response = $out

  test "high-value enterprise customer seen recently is high_value + vip, not at_risk" {
    input = {
      ltv: 1500,
      last_seen: 1704913600000,
      traits: {plan: "enterprise"},
      reference_time: 1705000000000
    }
    expect.to_contain ($response.segments) { value = "high_value" }
    expect.to_contain ($response.segments) { value = "vip" }
    expect.to_equal ($response.segment_count) { value = 2 }
  }

  test "low-value dormant customer is low_value + at_risk" {
    input = {
      ltv: 100,
      last_seen: 1699816000000,
      reference_time: 1705000000000
    }
    expect.to_contain ($response.segments) { value = "low_value" }
    expect.to_contain ($response.segments) { value = "at_risk" }
  }

  test "mid-value customer with no recency data is mid_value only" {
    input = {ltv: 500, reference_time: 1705000000000}
    expect.to_contain ($response.segments) { value = "mid_value" }
    expect.to_equal ($response.segment_count) { value = 1 }
  }
  guid = "pWg_S_ZbmLWiqBpoMj-XG6bRntI"
}
