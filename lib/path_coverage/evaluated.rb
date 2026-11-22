module PathCoverage
  # The code Ruby can run, as every walk of a covered file sees it.
  # The operand of a defined? never runs: defined? only asks what
  # it would be. So nothing in it is a decision, a row, a loop, a
  # rescue or a method, and nothing is ever inserted in it, which
  # would change what defined? answers.
  module Evaluated
    # The nodes whose children never run.
    ASKING = %i[defined_node].freeze

    # node's children that can run: none of a defined?'s.
    def self.children(node)
      ASKING.include?(node.type) ? [] : node.compact_child_nodes
    end

    # The part of a Prism visitor that visits only code that can
    # run, so it never descends into a defined?'s operand.
    module Visitor
      # Visits nothing in node, a defined?, whose operand never runs.
      def visit_defined_node(_node) = nil
    end
  end
end
