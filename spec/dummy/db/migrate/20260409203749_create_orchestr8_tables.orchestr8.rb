# frozen_string_literal: true

# This migration comes from orchestr8 (originally 20260407000000)
class CreateOrchestr8Tables < ActiveRecord::Migration[7.1]
  def change
    create_table :orchestr8_workflows do |t|
      t.string :type, null: false
      t.string :status, null: false, default: "pending"
      t.json :arguments, default: {}
      t.json :globals, default: {}
      t.datetime :started_at
      t.datetime :finished_at
      t.timestamps
    end

    add_index :orchestr8_workflows, :type
    add_index :orchestr8_workflows, :status

    create_table :orchestr8_steps do |t|
      t.references :workflow, null: false, foreign_key: { to_table: :orchestr8_workflows }
      t.string :name, null: false
      t.string :job_class, null: false
      t.string :status, null: false, default: "pending"
      t.json :output
      t.text :error
      t.string :queue
      t.string :on_failure, null: false, default: "halt"
      t.string :active_job_id
      t.datetime :started_at
      t.datetime :finished_at
      t.timestamps
    end

    add_index :orchestr8_steps, [:workflow_id, :status]
    add_index :orchestr8_steps, [:workflow_id, :name], unique: true
    add_index :orchestr8_steps, :active_job_id

    create_table :orchestr8_step_dependencies do |t|
      t.references :step, null: false, foreign_key: { to_table: :orchestr8_steps }
      t.references :dependency, null: false, foreign_key: { to_table: :orchestr8_steps }
    end

    add_index :orchestr8_step_dependencies, [:step_id, :dependency_id], unique: true,
              name: "idx_orchestr8_step_deps_unique"
  end
end
