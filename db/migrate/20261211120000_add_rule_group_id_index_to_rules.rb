class AddRuleGroupIdIndexToRules < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  INDEX_NAME = 'index_rules_on_rule_group_id'.freeze

  def up
    # A failed concurrent build leaves an INVALID index behind, which if_not_exists would then skip
    remove_index :rules, name: INDEX_NAME, algorithm: :concurrently if invalid_index?

    add_index :rules, :rule_group_id,
              name: INDEX_NAME,
              algorithm: :concurrently,
              if_not_exists: true
  end

  def down
    remove_index :rules, name: INDEX_NAME, algorithm: :concurrently, if_exists: true
  end

  private

  def invalid_index?
    select_value(<<~SQL.squish).present?
      SELECT 1 FROM pg_index WHERE indexrelid = to_regclass('#{INDEX_NAME}') AND NOT indisvalid
    SQL
  end
end
