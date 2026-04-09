# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_04_09_203749) do
  create_table "orchestr8_step_dependencies", force: :cascade do |t|
    t.integer "dependency_id", null: false
    t.integer "step_id", null: false
    t.index ["dependency_id"], name: "index_orchestr8_step_dependencies_on_dependency_id"
    t.index ["step_id", "dependency_id"], name: "idx_orchestr8_step_deps_unique", unique: true
    t.index ["step_id"], name: "index_orchestr8_step_dependencies_on_step_id"
  end

  create_table "orchestr8_steps", force: :cascade do |t|
    t.string "active_job_id"
    t.datetime "created_at", null: false
    t.text "error"
    t.datetime "finished_at"
    t.string "job_class", null: false
    t.string "name", null: false
    t.string "on_failure", default: "halt", null: false
    t.json "output"
    t.string "queue"
    t.datetime "started_at"
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.integer "workflow_id", null: false
    t.index ["active_job_id"], name: "index_orchestr8_steps_on_active_job_id"
    t.index ["workflow_id", "name"], name: "index_orchestr8_steps_on_workflow_id_and_name", unique: true
    t.index ["workflow_id", "status"], name: "index_orchestr8_steps_on_workflow_id_and_status"
    t.index ["workflow_id"], name: "index_orchestr8_steps_on_workflow_id"
  end

  create_table "orchestr8_workflows", force: :cascade do |t|
    t.json "arguments", default: {}
    t.datetime "created_at", null: false
    t.datetime "finished_at"
    t.json "globals", default: {}
    t.datetime "started_at"
    t.string "status", default: "pending", null: false
    t.string "type", null: false
    t.datetime "updated_at", null: false
    t.index ["status"], name: "index_orchestr8_workflows_on_status"
    t.index ["type"], name: "index_orchestr8_workflows_on_type"
  end

  add_foreign_key "orchestr8_step_dependencies", "orchestr8_steps", column: "dependency_id"
  add_foreign_key "orchestr8_step_dependencies", "orchestr8_steps", column: "step_id"
  add_foreign_key "orchestr8_steps", "orchestr8_workflows", column: "workflow_id"
end
