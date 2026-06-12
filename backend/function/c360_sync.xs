function "c360_sync" {
  description = "Normalize a batch of warehouse rows, compute segments, and idempotently upsert customer profiles keyed on customer_key. Records a c360_sync_run with row counts and any per-row errors. Re-running with the same rows updates profiles in place rather than duplicating."

  input {
    json rows { description = "Array of raw warehouse row objects" }
    json mapping { description = "Canonical field => source column name mapping" }
    json trait_columns? { description = "Array of source column names to fold into traits" }
    text source?="snowflake" { description = "Origin of the rows (snowflake or manual)" }
  }

  stack {
    db.add "c360_sync_run" {
      data = {
        source: $input.source,
        status: "running",
        rows_in: 0,
        rows_upserted: 0,
        rows_failed: 0
      }
    } as $run

    var $rows_in { value = ($input.rows|count) }
    var $upserted { value = 0 }
    var $failed { value = 0 }
    var $errors { value = [] }

    foreach ($input.rows) {
      each as $row {
        function.run "c360_normalize_row" {
          input = {row: $row, mapping: $input.mapping, trait_columns: $input.trait_columns}
        } as $norm

        conditional {
          if (($norm.customer_key == null) || ($norm.customer_key == "")) {
            var.update $failed { value = (($failed) + 1) }
            var.update $errors { value = ($errors|push:{reason: "missing customer_key", row: $row}) }
          }
          else {
            function.run "c360_segment" {
              input = {ltv: ($norm|get:"ltv"), last_seen: ($norm|get:"last_seen"), traits: ($norm|get:"traits")}
            } as $seg

            db.add_or_edit "c360_profile" {
              field_name = "customer_key"
              field_value = $norm.customer_key
              data = {
                customer_key: $norm.customer_key,
                email: ($norm|get:"email"),
                name: ($norm|get:"name"),
                traits: ($norm|get:"traits"),
                segments: $seg.segments,
                ltv: ($norm|get:"ltv"),
                last_seen: ($norm|get:"last_seen"),
                source: $input.source,
                updated_at: now
              }
            } as $profile

            var.update $upserted { value = (($upserted) + 1) }
          }
        }
      }
    }

    var $final_status { value = "success" }
    conditional {
      if ($failed > 0) {
        var.update $final_status { value = "partial" }
      }
    }

    db.edit "c360_sync_run" {
      field_name = "id"
      field_value = $run.id
      data = {
        finished_at: now,
        rows_in: $rows_in,
        rows_upserted: $upserted,
        rows_failed: $failed,
        errors: $errors,
        status: $final_status
      }
    } as $updated_run
  }

  response = $updated_run
  guid = "CrWm5Jvp-WU0aHAfLEb37T3SOdQ"
}
