// List customer profiles, optionally filtered by source.
query "profiles" verb=GET {
  api_group = "Customer360Activation"

  input {
    text source? { description = "Filter to one source (snowflake or manual)" }
    int page?=1 filters=min:1
    int per_page?=50 filters=min:1|max:200
  }

  stack {
    db.query "c360_profile" {
      where = $db.c360_profile.source ==? $input.source
      sort = {created_at: "desc"}
      return = {type: "list", paging: {page: $input.page, per_page: $input.per_page, totals: true}}
    } as $profiles
  }

  response = $profiles
  guid = "2p_nvyZ5498eSIcny53pioEg77Q"
}
