table "c360_activation" {
  auth = false

  schema {
    int id
    timestamp created_at?=now
    timestamp sent_at?
    int profile_id? {
      table = "c360_profile"
    }
    enum target?="webhook" {
      values = ["postgres", "webhook", "custom"]
    }
    json payload?
    enum status?="pending" {
      values = ["pending", "sent", "failed"]
    }
    int attempts?=0
    text last_error? filters=trim
  }

  index = [
    {type: "primary", field: [{name: "id"}]}
    {type: "btree", field: [{name: "profile_id"}]}
    {type: "btree", field: [{name: "status"}]}
  ]
  guid = "wBzAVoMqd2iV-wkEq_DrIMgRjyQ"
}
