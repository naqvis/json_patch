require "./spec_helper"

private def load_json(path) : JSON::Any
  JSON.parse(File.read(path))
end

describe "json-patch-tests conformance" do
  test_files = [
    "spec/support/tests.json",
    "spec/support/spec_tests.json",
  ]

  test_files.each do |file|
    next unless File.exists?(file)

    cases = load_json(file).as_a
    cases.each_with_index do |test_case, index|
      doc = test_case["doc"]?
      patch = test_case["patch"]?
      expected = test_case["expected"]?
      # The suite encodes "expect failure" as the presence of an `error`
      # key whose value is a human-readable message string (never a bool).
      error = test_case.as_h.has_key?("error")
      comment = test_case["comment"]?.try(&.as_s?) || "case #{index}"
      disabled = test_case["disabled"]?.try(&.as_bool?) || false

      next unless doc && patch

      # Narrow to non-nilable locals so the `it` closure sees concrete
      # `JSON::Any` values rather than `JSON::Any?`.
      d : JSON::Any = doc
      p : JSON::Any = patch

      # Skip tests disabled by the upstream suite authors.
      next if disabled

      # Our implementation supports negative array indices as a deliberate
      # extension (see design spec). The conformance suite expects strict
      # RFC 6902 behavior which rejects them. Skip error-expecting tests
      # whose patch paths contain negative numeric indices (e.g. /-1).
      next if error && p.as_a?.try &.any? { |op|
                (op["path"]?.try(&.as_s?) || "").split('/').any?(&.matches?(/^-\d+$/))
              }

      it "#{File.basename(file)} ##{index}: #{comment}" do
        if error
          expect_raises(JSONPatch::Error) do
            JSONPatch.parse(p.to_json).apply_to(d)
          end
        else
          result = JSONPatch.parse(p.to_json).apply_to(d)
          if exp = expected
            result.should eq(exp)
          else
            result.should eq(d)
          end
        end
      end
    end
  end
end
