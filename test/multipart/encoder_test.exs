defmodule Multipart.EncoderTest do
  use ExUnit.Case, async: true

  alias Multipart.Encoder
  alias Multipart.Part

  test "encode returns iodata when all parts are in memory" do
    parts = [
      Part.form("name", "Ada"),
      Part.file("file", {:content, "hi", "file.bin"})
    ]

    multipart = Multipart.new(parts, boundary: "boundary")

    {content_type, body} = Encoder.encode(multipart)

    assert content_type == "multipart/form-data; boundary=boundary"
    assert Part.iodata?(body)

    binary = IO.iodata_to_binary(body)

    assert binary =~ "--boundary"
    assert binary =~ "Content-Disposition: form-data; name=\"name\""
    assert binary =~ "Content-Disposition: form-data;"
    assert binary =~ "name=\"file\""
    assert binary =~ "filename=\"file.bin\""
    assert binary =~ "hi"
  end

  test "encode returns a stream when any part is streamed" do
    stream = Stream.map(1..3, &Integer.to_string/1)
    part = %Part{body: stream, params: %{"name" => "numbers"}}

    multipart = Multipart.new([part], boundary: "boundary")

    {_content_type, body} = Encoder.encode(multipart)

    assert Enumerable.impl_for(body) != nil
    refute Part.iodata?(body)
  end

  test "content_length returns ok when all sizes are known" do
    parts = [
      Part.form("name", "Ada"),
      Part.file("file", {:content, "hi", "file.bin"})
    ]

    multipart = Multipart.new(parts, boundary: "boundary")

    assert {:ok, len} = Encoder.content_length(multipart)
    {_content_type, body} = Encoder.encode(multipart)

    assert len == IO.iodata_length(body)
  end

  test "content_length returns unknown when any size is unknown" do
    stream = Stream.map(1..3, &Integer.to_string/1)
    part = %Part{body: stream, params: %{"name" => "numbers"}}

    multipart = Multipart.new([part], boundary: "boundary")

    assert :unknown == Encoder.content_length(multipart)
  end

  test "rejects control characters in disposition params" do
    part = %Part{
      body: "x",
      params: %{"name" => "file", "filename" => "bad\r\nX-Injected: 1"},
      size: 1
    }

    multipart = %Multipart{parts: [part], boundary: "boundary"}

    assert_raise ArgumentError, ~r/control characters/i, fn ->
      Encoder.encode(multipart)
    end
  end

  test "rejects control characters in custom part headers during encoding" do
    part = %Part{
      body: "x",
      headers: [{"X-Test", "ok\r\nX-Injected: 1"}],
      params: %{"name" => "numbers"},
      size: 1
    }

    multipart = %Multipart{parts: [part], boundary: "boundary"}

    assert_raise ArgumentError, ~r/control characters/i, fn ->
      Encoder.encode(multipart)
    end
  end
end
