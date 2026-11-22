require_relative 'condition'
require_relative 'decision_paths'
require_relative 'decision_tree'
require_relative 'kinds'

module PathCoverage
  # The parts of a decision's code that a row can be inside, each
  # run on some of the decision's paths: its arms of statements,
  # and its leaves, as PathsTree places rows among them.
  module PathsRegions
    # Part of a decision's code that a row can be inside: an arm of
    # statements, or a leaf; owner the key of the decision's row,
    # range its bytes, arm its arm's name, nil for a leaf, on
    # the indices of the decision's possible paths that run it, and
    # leaf a leaf's index among the decision's leaves, nil for an arm,
    # leaves its arm's Leaving word, nil for a leaf or an arm that
    # does not leave the method, and tested true for a leaf whose
    # outcome is its truthiness, so a decision that is the whole of
    # it gives it its value, false for any other region.
    Region = Data.define(:owner, :range, :arm, :on, :leaf, :leaves,
                         :tested)

    # The regions of condition, the decision of the row keyed owner:
    # its arms', and its leaves'.
    def self.of(source, owner, condition)
      possible = DecisionPaths.possible(condition)
      node = DecisionTree.node(source, condition, possible,
                               (0..).each)
      arm_regions(owner, condition, node) +
        leaf_regions(owner, condition, possible)
    end

    # The regions of condition's leaves, in no arm, each run on
    # the paths of possible with an outcome at its index, and tested
    # when its outcome is its truthiness.
    def self.leaf_regions(owner, condition, possible)
      truthy = Kinds.truthy_leaves(condition)
      condition.leaves.each_with_index.map do |range, index|
        skipped = possible.each_index.group_by do |i|
          possible[i][index].nil?
        end
        on = skipped.fetch(false, [])
        Region.new(owner:, range:, arm: nil, on:, leaf: index,
                   leaves: nil, tested: truthy.include?(range))
      end
    end

    # The regions of the arms in condition, node its tree, each
    # operand's node at its own index: of its own arms, and of
    # those of each condition nested in it, in an operand or in
    # an arm's body.
    def self.arm_regions(owner, condition, node)
      built = condition.operands.zip(node[:operands])
      built.flat_map do |operand, operand_node|
        case operand
        when Condition then arm_regions(owner, operand, operand_node)
        when Arm then arm_region(owner, operand, operand_node)
        else []
        end
      end
    end

    # The regions of arm, node its node: its own, named by its
    # kind and run on the paths that take it, none for an arm
    # with no statements, which holds no row; then its body's.
    def self.arm_region(owner, arm, node)
      body = arm.body ? arm_regions(owner, arm.body, node[:body]) : []
      return body if arm.extent.nil?

      cells = node[:cells]
      on = cells.each_index.group_by { cells[_1] }.fetch(true, [])
      own = Region.new(owner:, range: arm.extent, arm: arm.kind.to_s,
                       on:, leaf: nil, leaves: arm.leaves,
                       tested: false)
      [own, *body]
    end
  end
end
