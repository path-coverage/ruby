require 'json'
require_relative 'kinds'
require_relative 'measured_by'
require_relative 'report_text'
require_relative 'tally'

module PathCoverage
  # The base reporter: the result as raw JSON, which every
  # other reporter can read back.
  module JsonWriter
    # The URL of the schema the JSON report follows.
    SCHEMA = 'https://path-coverage.github.io/schemas/v3/' \
             'path_coverage.schema.json'.freeze

    # Writes operands, as Result gives them, paths, as
    # PathsReport gives them, and totals, as JsonReports.totals
    # gives them, to path as {"decisions": {decision: [counts, ...]},
    # "paths": {decision: {leaves:, taken:}}, "totals": {"alone":
    # [taken, possible]}}.
    # parts are json's.
    def self.write(operands, path, paths = {}, **parts)
      File.write(path, json(operands, paths, **parts))
    end

    # The keys of parts listed as { decision => [{path:, tests:}] }:
    # each path taken that a treatment rules out, as
    # Result#outside gives them.
    LISTED = %i[outside].freeze

    # operands, and any paths, and parts' outside:, totals:,
    # flows:, as WithinMethods.listed gives them, and tree:, as
    # WithinMethods.tree gives it, as the JSON report's text, with
    # parts' fingerprint:, as Configuration#fingerprint gives
    # it, the names of the kinds measured, the tools that measured
    # it and their versions, and parts' reached:,
    # as Recorder#reached gives it, even empty, as a run that
    # reached no statement says so; none when not given; parts'
    # limits:, { "loops" =>, "max_paths" => } the flows were
    # listed with; headed by its schema's URL. Every Tally in it is
    # listed by its tests' keys, and its tests name each key's test,
    # as Tally.jsonable lists them.
    def self.json(operands, paths = {}, **parts)
      fingerprint = parts.fetch(:fingerprint, {})
      report = { '$schema' => SCHEMA, 'decisions' => operands,
                 **fingerprint }
      report['paths'] = paths unless paths.empty?
      report.merge!(lists(parts), counted(parts), kept(parts))
      report['kinds'] = Kinds.names
      report['measured_by'] = MeasuredBy.versions
      JSON.pretty_generate(ReportText.utf8(Tally.jsonable(report)))
    end

    # { "reached" =>, "loops" =>, "max_paths" => } of parts'
    # reached:, when given, and limits:, when given.
    def self.counted(parts)
      reached = parts.slice(:reached).transform_keys(&:to_s)
      reached.merge(parts.fetch(:limits, {}))
    end

    # The keys of parts written as they are, when not empty.
    KEPT = %i[totals flows tree].freeze

    # { key => its value } of each of parts' KEPT keys that has
    # a value not empty.
    def self.kept(parts)
      KEPT.filter_map do |key|
        value = parts.fetch(key, {})
        [key.to_s, value] unless value.empty?
      end.to_h
    end

    # { key => its list } of each of parts' LISTED keys that
    # has one, as listed gives them.
    def self.lists(parts)
      LISTED.filter_map do |key|
        taken = parts.fetch(key, {})
        [key.to_s, listed(taken)] unless taken.empty?
      end.to_h
    end

    # taken, { decision => { path => Tally } }, as JSON lists it,
    # eg { 'k.rb:2:2' => [{ path: [true, false], tests: Tally }] }.
    def self.listed(taken)
      taken.transform_values do |tallies|
        tallies.map { |path, tests| { path:, tests: } }
      end
    end
  end
end
