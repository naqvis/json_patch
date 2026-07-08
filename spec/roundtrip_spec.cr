require "./spec_helper"

private CORPUS = [
  %({"x": 1}),
  %({"x": 1, "y": 2}),
  %({"x": 1, "arr": [1, 2, 3]}),
  %({"o": {"a": 1, "b": {"c": 2}}}),
  %({"a/b": 1, "c~d": 2}),
  %([1, 2, 3, 4, 5]),
  %({"nested": [{"k": "v"}, {"k": "w"}]}),
  %({"root": null}),
  %({}),
  %([]),
  %("string"),
  %(42),
  %(true),
  %(null),
]

describe "diff/apply roundtrip" do
  CORPUS.each do |before_raw|
    CORPUS.each do |after_raw|
      next if before_raw == after_raw

      it "#{before_raw} -> #{after_raw}" do
        before = JSON.parse(before_raw)
        after = JSON.parse(after_raw)
        patch = before.diff(after)
        result = patch.apply_to(before)
        result.should eq(after)
      end
    end
  end
end
