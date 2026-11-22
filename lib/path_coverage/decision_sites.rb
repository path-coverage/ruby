require_relative 'decision'

module PathCoverage
  # Decision mode's decisions in one file, each known by its site:
  # the one node it is the decision of, by the node_id Prism gives
  # it in every parse of the file. A node is a decision exactly
  # when it is a site, never because it starts where one does, as
  # the statements holding an if first do.
  class DecisionSites
    # The sites of decisions, { decision => Condition }, as
    # Manifest.decisions gives them for the file at path. A
    # decision named in another file is refused: a row would be
    # named by one path and its decision by another.
    def initialize(path, decisions)
      @decisions = decisions
      @names = decisions.to_h do |name, condition|
        unless Decision.path_of(name) == path
          raise ArgumentError, "decision #{name} is not in #{path}"
        end

        [condition.site, name]
      end
    end

    # The name of the decision node is the site of, eg "k.rb:2:5";
    # nil when node is the site of none.
    def name_of(node)
      @names[node.node_id]
    end

    # The Condition of the decision node is the site of; nil when
    # node is the site of none.
    def condition_of(node)
      name = name_of(node)
      return nil if name.nil?

      @decisions.fetch(name)
    end
  end
end
