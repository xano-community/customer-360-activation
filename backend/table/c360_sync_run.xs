table "c360_sync_run" {
  auth = false

  schema {
    int id
    timestamp created_at?=now
    timestamp finished_at?
    text source? filters=trim
    int rows_in?=0
    int rows_upserted?=0
    int rows_failed?=0
    enum status?="success" {
      values = ["running", "success", "partial", "failed"]
    }
    json errors?
  }

  index = [
    {type: "primary", field: [{name: "id"}]}
    {type: "btree", field: [{name: "status"}]}
  ]
  guid = "O-SwfHAoYfclsJmucdYhGHLy2y0"
}
