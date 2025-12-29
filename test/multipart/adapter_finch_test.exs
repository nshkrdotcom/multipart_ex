defmodule Multipart.Adapter.FinchTest do
  use ExUnit.Case, async: true

  alias Multipart.Adapter.Finch
  alias Multipart.Part

  test "build returns stream body and headers" do
    {headers, {:stream, stream}} = Finch.build(%{name: "Ada"})

    assert Enumerable.impl_for(stream) != nil
    refute Part.iodata?(stream)
    assert Enum.any?(headers, fn {key, _} -> key == "content-type" end)
    assert Enum.any?(headers, fn {key, _} -> key == "content-length" end)
  end

  test "omits content-length when any part size is unknown" do
    stream = Stream.map(1..3, &Integer.to_string/1)
    part = %Part{body: stream, params: %{"name" => "numbers"}}

    multipart = Multipart.new([part], boundary: "boundary")

    {headers, {:stream, _stream}} = Finch.build(multipart)

    refute Enum.any?(headers, fn {key, _} -> key == "content-length" end)
  end
end
