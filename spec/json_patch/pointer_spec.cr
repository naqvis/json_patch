require "../spec_helper"

describe JSON::Any do
  # --- RFC 6901 pointer ---

  describe "RFC 6901 pointer" do
    doc = JSON.parse(%({"foo": {"bar": [1, 2, {"baz": "x"}]}}))

    it "#at returns the value at a pointer" do
      doc.at("/foo/bar/0").raw.should eq 1_i64
      doc.at("/foo/bar/2/baz").raw.should eq "x"
      doc.at("").should eq doc
    end

    it "#at? returns nil for missing paths" do
      doc.at?("/missing").should be_nil
      doc.at?("/foo/bar/99").should be_nil
      doc.at?("/foo/bar/0").try(&.raw).should eq 1_i64
    end

    it "#has? reports existence" do
      doc.has?("/foo/bar/0").should be_true
      doc.has?("/missing").should be_false
      doc.has?("").should be_true
    end

    it "#at raises InvalidPointer for malformed pointers" do
      expect_raises(JSONPatch::InvalidPointer) { doc.at("foo") }
    end

    it "decodes ~1 and ~0 per RFC 6901" do
      weird = JSON.parse(%({"a/b": 1, "c~d": 2}))
      weird.at("/a~1b").raw.should eq 1_i64
      weird.at("/c~0d").raw.should eq 2_i64
    end
  end

  # --- structural equality (stdlib JSON::Any#== is already structural) ---

  describe "==" do
    it "ignores object key order" do
      a = JSON.parse(%({"a": 1, "b": 2}))
      b = JSON.parse(%({ "b": 2, "a": 1 }))
      a.should eq(b)
    end

    it "respects array order" do
      a = JSON.parse(%([1, 2, 3]))
      b = JSON.parse(%([3, 2, 1]))
      a.should_not eq(b)
    end

    it "distinguishes types" do
      a = JSON.parse(%("1"))
      b = JSON.parse(%(1))
      a.should_not eq(b)
    end
  end
end
