defmodule Multipart.FormTest do
  use ExUnit.Case, async: true

  alias Multipart.Form

  describe "serialize/2" do
    test "preserves input order for pair lists and duplicate keys" do
      data = [{"beta", "2"}, {"alpha", "1"}, {"beta", "3"}]

      assert Form.serialize(data) == data
    end

    test "serializes nested maps and lists with bracket strategy" do
      data = %{
        "user" => %{"name" => "Sam", "tags" => ["dev", "ops"]},
        "active" => "true"
      }

      pairs = Form.serialize(data, strategy: :bracket)

      assert Enum.sort(pairs) ==
               Enum.sort([
                 {"active", "true"},
                 {"user[name]", "Sam"},
                 {"user[tags][]", "dev"},
                 {"user[tags][]", "ops"}
               ])
    end

    test "serializes lists with dot strategy list formats" do
      data = %{roles: ["admin", "staff"]}

      assert Enum.sort(Form.serialize(data, strategy: :dot)) ==
               Enum.sort([
                 {"roles", "admin"},
                 {"roles", "staff"}
               ])

      assert Enum.sort(Form.serialize(data, strategy: :dot, list_format: :index)) ==
               Enum.sort([
                 {"roles[0]", "admin"},
                 {"roles[1]", "staff"}
               ])

      assert Enum.sort(Form.serialize(data, strategy: :dot, list_format: :dot_index)) ==
               Enum.sort([
                 {"roles.0", "admin"},
                 {"roles.1", "staff"}
               ])
    end

    test "rejects nested structures with flat strategy" do
      assert_raise ArgumentError, fn ->
        Form.serialize(%{user: %{name: "Sam"}}, strategy: :flat)
      end

      assert_raise ArgumentError, fn ->
        Form.serialize(%{roles: ["admin", "staff"]}, strategy: :flat)
      end
    end

    test "handles nil values" do
      data = %{name: nil, age: "10"}

      assert Form.serialize(data, nil: :skip) == [{"age", "10"}]

      assert Enum.sort(Form.serialize(data, nil: :empty)) ==
               Enum.sort([
                 {"name", ""},
                 {"age", "10"}
               ])
    end

    test "treats scalar structs as leaf values" do
      date = ~D[2026-03-11]

      assert Form.serialize(%{published_on: date}) == [{"published_on", date}]
    end
  end

  describe "to_parts/2" do
    test "preserves embedded parts and assigns a missing name from the form key" do
      preserved = Multipart.Part.form("original", "value")
      [part] = Form.to_parts(%{wrapped: preserved})

      assert part.params["name"] == "original"
      assert part.body == "value"

      unnamed = %Multipart.Part{body: "payload", params: %{}, size: 7}
      [named_part] = Form.to_parts(%{upload: unnamed})

      assert named_part.params["name"] == "upload"
      assert named_part.body == "payload"
    end
  end
end
