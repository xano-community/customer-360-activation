table "c360_profile" {
  auth = false

  schema {
    int id
    timestamp created_at?=now
    timestamp updated_at?
    text customer_key filters=trim
    text email? filters=trim
    text name? filters=trim
    json traits?
    json segments?
    decimal ltv?
    timestamp last_seen?
    enum source?="manual" {
      values = ["snowflake", "manual"]
    }
  }

  index = [
    {type: "primary", field: [{name: "id"}]}
    {type: "btree|unique", field: [{name: "customer_key"}]}
    {type: "btree", field: [{name: "source"}]}
  ]
  guid = "ZJNQp1tcwqo3S2GpShGa1FEj4wo"
}
