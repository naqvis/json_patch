require "../spec_helper"

describe JSONPatch do
  it ".merge applies a merge patch (null removes a key)" do
    target = JSON.parse(%({"name": "John", "age": 24, "height": 3.21}))
    patch = JSON.parse(%({"height": null, "name": "Jane"}))
    result = JSONPatch.merge(target, patch)
    result.should eq(JSON.parse(%({"age": 24, "name": "Jane"})))
  end

  it ".merge replaces arrays wholesale" do
    target = JSON.parse(%({"arr": [1, 2, 3]}))
    patch = JSON.parse(%({"arr": [9]}))
    JSONPatch.merge(target, patch).should eq(JSON.parse(%({"arr": [9]})))
  end

  it ".merge does not mutate the target" do
    target = JSON.parse(%({"a": 1}))
    patch = JSON.parse(%({"a": 2}))
    JSONPatch.merge(target, patch)
    target.should eq(JSON.parse(%({"a": 1})))
  end

  it ".merge_patch produces a patch that roundtrips" do
    before = JSON.parse(%({"name": "John", "age": 24, "height": 3.21}))
    after = JSON.parse(%({"name": "Jane", "age": 24}))
    patch = JSONPatch.merge_patch(before, after)
    JSONPatch.merge(before, patch).should eq(after)
  end

  it ".compose combines two merge patches" do
    a = JSON.parse(%({"height": null, "name": "Jane"}))
    b = JSON.parse(%({"age": 4.23, "eyes": "blue"}))
    combined = JSONPatch.compose(a, b)
    base = JSON.parse(%({"name": "John", "age": 24, "height": 3.21}))
    sequential = JSONPatch.merge(JSONPatch.merge(base, a), b)
    JSONPatch.merge(base, combined).should eq(sequential)
  end

  it "merge patch with null at root replaces document with null" do
    target = JSON.parse(%({"a": 1}))
    patch = JSON.parse(%(null))
    JSONPatch.merge(target, patch).raw.should be_nil
  end
end

describe JSON::Any do
  it "#merge is the fluent form" do
    target = JSON.parse(%({"a": 1}))
    patch = JSON.parse(%({"a": 2, "b": 3}))
    target.merge(patch).should eq(JSON.parse(%({"a": 2, "b": 3})))
  end
end
