require_relative 'condition'
require_relative 'kinds'

module PathCoverage
  # A decision's tree: a grid whose columns are paths, as its fold
  # in the source report shows it.
  module DecisionTree
    # { operator:, cells:, operands: } for condition, a column for
    # each of outcomes, each path's outcomes, in the order given.
    # Every node has cells, one per column: a leaf { text:, cells: }
    # its outcome, nil where unreached; a condition { operator:,
    # cells:, operands: } its value; an arm { arm:, text:, cells:,
    # body: } whether the column took it, body being its
    # condition's tree, nil for a plain arm. Texts are cut from
    # source at the manifest's ranges. An elsif's tree is labelled
    # elsif, as it is written.
    def self.built(source, condition, outcomes)
      tree = node(source, condition, outcomes, (0..).each)
      return tree unless elsif?(source, condition)

      tree.merge(label: 'elsif')
    end

    # True for an if decision written as an elsif: an if's extent
    # starts at its keyword.
    def self.elsif?(source, condition)
      condition.operator == 'if' &&
        source.byteslice(condition.extent.begin, 5) == 'elsif'
    end

    # The tree of condition, as its kind builds it, each leaf
    # taking the next index of leaves, so leaves pair with path
    # entries left to right.
    def self.node(source, condition, outcomes, leaves)
      kind = Kinds.of(condition.operator)
      kind.node(source, condition, outcomes, leaves)
    end

    # condition's operands' nodes, leaves and nested conditions
    # built in order, its arms left for arms to build after.
    def self.operands_of(source, condition, outcomes, leaves)
      nodes = condition.operands.map do |operand|
        case operand
        when Condition then node(source, operand, outcomes, leaves)
        when Arm then operand
        else leaf(source, operand, outcomes, leaves.next)
        end
      end
      Kinds.of(condition.operator).texted(source, condition, nodes)
    end

    # condition's node from its operands' nodes, its arms built in
    # order, as each arm's cells follow from those of the operand
    # that decides it: the last operand before it that is no arm,
    # eg a ternary's predicate, or x in x or return t.
    def self.arms(source, condition, built, outcomes, leaves)
      then_on = THEN_ON[condition.operator]
      operands = built.each_with_index.map do |operand, index|
        next operand unless operand.is_a?(Arm)

        deciding = built.take(index).grep_v(Arm).last
        decided = [deciding[:cells], then_on]
        arm(source, operand, decided, outcomes, leaves)
      end
      operator = condition.operator
      cells = Kinds.of(operator).value(operator, operands)
      { operator: condition.operator, cells:, operands: }
    end

    # An arm's text, nil for one with no statements.
    def self.text_of(source, arm)
      arm.extent ? source.byteslice(arm.extent) : nil
    end

    # One arm of a ternary, an if or an unless: its text, nil
    # for an arm with no statements, whether each column took
    # it, from the predicate's cells and the outcome on which
    # its choice takes its then arm, and the tree of its
    # condition.
    def self.arm(source, arm, (decided, then_on), outcomes, leaves)
      picked = arm.kind == :then ? then_on : !then_on
      body = arm.body ? node(source, arm.body, outcomes, leaves) : nil
      {
        arm: arm.kind, text: text_of(source, arm), leaves: arm.leaves,
        cells: decided.map { |outcome| outcome == picked }, body:
      }
    end

    # One leaf's text and its outcome in each column.
    def self.leaf(source, range, outcomes, index)
      {
        text: source.byteslice(range),
        cells: outcomes.map { |path| path[index] }
      }
    end
  end
end
