require "../spec_helper"

describe JSON::Any do
  it "#diff produces no ops for equal values" do
    a = JSON.parse(%({"x": 1}))
    b = JSON.parse(%({"x": 1}))
    a.diff(b).empty?.should be_true
  end

  it "#diff emits replace for a changed leaf" do
    a = JSON.parse(%({"x": 1}))
    b = JSON.parse(%({"x": 2}))
    patch = a.diff(b)
    patch.size.should eq 1
    patch.first["op"].as_s.should eq "replace"
    patch.first["path"].as_s.should eq "/x"
  end

  it "#diff emits add for new keys" do
    a = JSON.parse(%({"x": 1}))
    b = JSON.parse(%({"x": 1, "y": 2}))
    patch = a.diff(b)
    patch.first["op"].as_s.should eq "add"
    patch.first["path"].as_s.should eq "/y"
  end

  it "#diff emits remove for deleted keys" do
    a = JSON.parse(%({"x": 1, "y": 2}))
    b = JSON.parse(%({"x": 1}))
    patch = a.diff(b)
    patch.first["op"].as_s.should eq "remove"
    patch.first["path"].as_s.should eq "/y"
  end

  it "#diff recurses into nested objects" do
    a = JSON.parse(%({"o": {"a": 1, "b": 2}}))
    b = JSON.parse(%({"o": {"a": 1, "b": 99}}))
    patch = a.diff(b)
    patch.first["op"].as_s.should eq "replace"
    patch.first["path"].as_s.should eq "/o/b"
  end

  it "#diff handles array element changes" do
    a = JSON.parse(%([1, 2, 3]))
    b = JSON.parse(%([1, 9, 3]))
    patch = a.diff(b)
    patch.first["op"].as_s.should eq "replace"
    patch.first["path"].as_s.should eq "/1"
  end

  it "#diff handles array append" do
    a = JSON.parse(%([1, 2]))
    b = JSON.parse(%([1, 2, 3]))
    patch = a.diff(b)
    patch.last["op"].as_s.should eq "add"
    patch.last["path"].as_s.should eq "/2"
  end

  it "#diff handles array truncate" do
    a = JSON.parse(%([1, 2, 3]))
    b = JSON.parse(%([1]))
    patch = a.diff(b)
    patch.map(&.["op"].as_s).should eq ["remove", "remove"]
    patch.map(&.["path"].as_s).should eq ["/2", "/1"]
  end

  it "#diff escapes pointer segments" do
    a = JSON.parse(%({"a/b": 1}))
    b = JSON.parse(%({"a/b": 2}))
    patch = a.diff(b)
    patch.first["path"].as_s.should eq "/a~1b"
  end

  it "#diff roundtrips: apply(diff(a,b), a) == b" do
    a = JSON.parse(%({"x": 1, "arr": [1, 2, {"k": "v"}], "o": {"a": 1}}))
    b = JSON.parse(%({"x": 99, "arr": [1, 2, {"k": "w"}, 4], "o": {"a": 1, "b": 2}}))
    a.diff(b).apply_to(a).should eq(b)
  end

  it "#diff replaces root when types differ" do
    a = JSON.parse(%({"x": 1}))
    b = JSON.parse(%([1, 2]))
    patch = a.diff(b)
    patch.first["op"].as_s.should eq "replace"
    patch.first["path"].as_s.should eq ""
  end
end
