require_relative 'leaving'

module PathCoverage
  # What each statement of a method's flow is as written, the top
  # its row is named by, eg if/else or =. It relies on its
  # includer's decision_at.
  module StatementTops
    TOPS = { call_node: '()', def_node: 'def' }.freeze

    # What statement is as written: a decision's operator, eg if,
    # when statement is the site of a decision, an elsif
    # being elsif, as written, an if or unless with an else
    # if/else or unless/else; else = for a write, Leaving's word,
    # return or raise, for a statement that leaves the method,
    # () for a call, def for a def inside it, value for anything
    # else.
    def top_of(statement)
      decision = decision_at(statement)
      return 'elsif' if decision && elsif?(statement)
      return with_else(decision.operator, statement) if decision
      return '=' if write?(statement)

      word = Leaving.word(statement)
      return word if word

      TOPS.fetch(statement.type, 'value')
    end

    # Example: if/else for if a then 1 else 2 end.
    # operator, a decision node's, with /else after it when node is an
    # if or an unless with an else, so its row names both arms;
    # operator alone for any other, eg a ?:, whose arms are ? and :.
    def with_else(operator, node)
      return operator unless %w[if unless].include?(operator)

      clause = operator == 'if' ? node.subsequent : node.else_clause
      clause&.type == :else_node ? "#{operator}/else" : operator
    end

    # True for an if written as an elsif.
    def elsif?(statement)
      statement.type == :if_node && statement.if_keyword == 'elsif'
    end

    # True for a write of any kind: of a variable, eg @x = 1
    # or x += 1, or a call Ruby makes of an index or attribute
    # write, eg a[i] = x or a.b = x.
    def write?(statement)
      statement.type.end_with?('_write_node') ||
        (statement.type == :call_node && statement.attribute_write?)
    end
  end
end
