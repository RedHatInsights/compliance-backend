# frozen_string_literal: true

# Methods that are related to getting hierarchical structure of rules and rule groups
module RuleTree
  extend ActiveSupport::Concern

  included do
    # Builds the hierarchical structure of groups and rules
    def rule_tree
      cached_rules = rules.order(:precedence).select(:id, :rule_group_id).group_by(&:rule_group_id)

      rule_groups.order(:precedence).select(:id, :ancestry, :title).arrange_serializable do |group, children|
        rule_group_node(group, children + rule_nodes(cached_rules[group.id]))
      end
    end

    private

    def rule_group_node(group, children)
      { id: group.id, type: :rule_group, title: group.title, children: children }
    end

    def rule_nodes(rules)
      (rules || []).map { |rule| { id: rule.id, type: :rule } }
    end
  end
end
