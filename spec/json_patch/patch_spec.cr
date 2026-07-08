require "../spec_helper"

describe JSONPatch::Patch do
  # --- parse & validate ---

  it "parses a valid patch array" do
    patch = JSONPatch.parse(%([{"op": "replace", "path": "/a", "value": 2}]))
    patch.size.should eq 1
    patch.empty?.should be_false
  end

  it "parses an empty patch" do
    patch = JSONPatch.parse("[]")
    patch.empty?.should be_true
    patch.size.should eq 0
  end

  it "rejects non-array input" do
    expect_raises(JSONPatch::InvalidPatch) { JSONPatch.parse(%({"op": "add"})) }
  end

  it "rejects operations missing required fields" do
    expect_raises(JSONPatch::InvalidPatch) { JSONPatch.parse(%([{"op": "add"}])) }
    expect_raises(JSONPatch::InvalidPatch) { JSONPatch.parse(%([{"path": "/a"}])) }
    expect_raises(JSONPatch::InvalidPatch) { JSONPatch.parse(%([{"op": "weird", "path": "/a"}])) }
  end

  it "validates op-specific fields" do
    expect_raises(JSONPatch::InvalidPatch) { JSONPatch.parse(%([{"op": "add", "path": "/a"}])) }
    expect_raises(JSONPatch::InvalidPatch) { JSONPatch.parse(%([{"op": "move", "path": "/a"}])) }
  end

  it "roundtrips to JSON" do
    patch = JSONPatch.parse(%([{"op": "replace", "path": "/a", "value": 2}]))
    JSON.parse(patch.to_json).should eq JSON.parse(%([{"op": "replace", "path": "/a", "value": 2}]))
  end

  it "iterates operations" do
    patch = JSONPatch.parse(%([{"op": "add", "path": "/a", "value": 1},{"op": "remove", "path": "/b"}]))
    ops = [] of String
    patch.each { |op| ops << op["op"].as_s }
    ops.should eq ["add", "remove"]
  end

  # --- add / remove / replace ---

  it "add sets an object member" do
    doc = JSON.parse(%({"a": 1}))
    patched = JSONPatch.parse(%([{"op": "add", "path": "/b", "value": 2}])).apply_to(doc)
    patched.should eq(JSON.parse(%({"a": 1, "b": 2})))
  end

  it "add appends to an array with '-'" do
    doc = JSON.parse(%([1, 2]))
    patched = JSONPatch.parse(%([{"op": "add", "path": "/-", "value": 3}])).apply_to(doc)
    patched.should eq(JSON.parse(%([1, 2, 3])))
  end

  it "add inserts into an array at index" do
    doc = JSON.parse(%([1, 3]))
    patched = JSONPatch.parse(%([{"op": "add", "path": "/1", "value": 2}])).apply_to(doc)
    patched.should eq(JSON.parse(%([1, 2, 3])))
  end

  it "add to root replaces the document" do
    doc = JSON.parse(%({"a": 1}))
    patched = JSONPatch.parse(%([{"op": "add", "path": "", "value": [1, 2]}])).apply_to(doc)
    patched.should eq(JSON.parse(%([1, 2])))
  end

  it "remove deletes an object member" do
    doc = JSON.parse(%({"a": 1, "b": 2}))
    patched = JSONPatch.parse(%([{"op": "remove", "path": "/a"}])).apply_to(doc)
    patched.should eq(JSON.parse(%({"b": 2})))
  end

  it "remove deletes an array element (shifts)" do
    doc = JSON.parse(%([1, 2, 3]))
    patched = JSONPatch.parse(%([{"op": "remove", "path": "/1"}])).apply_to(doc)
    patched.should eq(JSON.parse(%([1, 3])))
  end

  it "replace overwrites an existing value" do
    doc = JSON.parse(%({"a": 1}))
    patched = JSONPatch.parse(%([{"op": "replace", "path": "/a", "value": 99}])).apply_to(doc)
    patched.should eq(JSON.parse(%({"a": 99})))
  end

  it "replace to root replaces the document" do
    doc = JSON.parse(%({"a": 1}))
    patched = JSONPatch.parse(%([{"op": "replace", "path": "", "value": {"x": 1}}])).apply_to(doc)
    patched.should eq(JSON.parse(%({"x": 1})))
  end

  it "apply does not mutate the input" do
    doc = JSON.parse(%({"a": 1}))
    JSONPatch.parse(%([{"op": "replace", "path": "/a", "value": 99}])).apply_to(doc)
    doc.should eq(JSON.parse(%({"a": 1})))
  end

  it "raises MissingPath for unknown paths" do
    doc = JSON.parse(%({"a": 1}))
    expect_raises(JSONPatch::MissingPath) do
      JSONPatch.parse(%([{"op": "remove", "path": "/missing"}])).apply_to(doc)
    end
  end

  # --- move / copy / test ---

  it "move relocates a value" do
    doc = JSON.parse(%({"a": 1, "b": 2}))
    patched = JSONPatch.parse(%([{"op": "move", "from": "/a", "path": "/c"}])).apply_to(doc)
    patched.should eq(JSON.parse(%({"b": 2, "c": 1})))
  end

  it "copy duplicates a value" do
    doc = JSON.parse(%({"a": 1, "b": 2}))
    patched = JSONPatch.parse(%([{"op": "copy", "from": "/a", "path": "/c"}])).apply_to(doc)
    patched.should eq(JSON.parse(%({"a": 1, "b": 2, "c": 1})))
  end

  it "copy deep-copies nested structures (no aliasing)" do
    doc = JSON.parse(%({"a": [1, 2]}))
    patched = JSONPatch.parse(%([{"op": "copy", "from": "/a", "path": "/b"}])).apply_to(doc)
    patched2 = JSONPatch.parse(%([{"op": "add", "path": "/b/-", "value": 3}])).apply_to(patched)
    patched2.at("/a").size.should eq 2
    patched2.at("/b").size.should eq 3
  end

  it "test passes silently when value matches" do
    doc = JSON.parse(%({"a": 1}))
    patched = JSONPatch.parse(%([{"op": "test", "path": "/a", "value": 1}])).apply_to(doc)
    patched.should eq(doc)
  end

  it "test raises TestFailed when value differs" do
    doc = JSON.parse(%({"a": 1}))
    expect_raises(JSONPatch::TestFailed) do
      JSONPatch.parse(%([{"op": "test", "path": "/a", "value": 2}])).apply_to(doc)
    end
  end

  it "test against missing path raises TestFailed" do
    doc = JSON.parse(%({"a": 1}))
    expect_raises(JSONPatch::TestFailed) do
      JSONPatch.parse(%([{"op": "test", "path": "/missing", "value": 1}])).apply_to(doc)
    end
  end

  it "move from root is rejected" do
    doc = JSON.parse(%({"a": 1}))
    expect_raises(JSONPatch::InvalidOperation) do
      JSONPatch.parse(%([{"op": "move", "from": "", "path": "/x"}])).apply_to(doc)
    end
  end

  # --- JSON::Any#apply ---

  it "#apply is equivalent to Patch#apply_to" do
    doc = JSON.parse(%({"a": 1}))
    patch = JSONPatch.parse(%([{"op": "replace", "path": "/a", "value": 2}]))
    doc.apply(patch).should eq(patch.apply_to(doc))
    doc.apply(patch).should eq(JSON.parse(%({"a": 2})))
  end

  it "#apply accepts a parsed JSON::Any array as a patch" do
    doc = JSON.parse(%({"a": 1}))
    patch_any = JSON.parse(%([{"op": "replace", "path": "/a", "value": 2}]))
    doc.apply(patch_any).should eq(JSON.parse(%({"a": 2})))
  end
end
