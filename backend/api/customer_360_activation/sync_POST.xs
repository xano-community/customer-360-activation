// Normalize + segment + idempotently upsert a batch of warehouse rows.
query "sync" verb=POST {
  api_group = "Customer360Activation"

  input {
    json rows { description = "Array of raw warehouse row objects" }
    json mapping { description = "Canonical field => source column name mapping" }
    json trait_columns? { description = "Array of source column names to fold into traits" }
    text source?="snowflake" { description = "Origin of the rows (snowflake or manual)" }
  }

  stack {
    function.run "c360_sync" {
      input = {rows: $input.rows, mapping: $input.mapping, trait_columns: $input.trait_columns, source: $input.source}
    } as $result
  }

  response = $result
  guid = "um0CeREirWmJOMVG7USaGrXI6-Y"
}
