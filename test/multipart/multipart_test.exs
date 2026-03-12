defmodule MultipartTest do
  use ExUnit.Case, async: true

  alias Multipart.Encoder
  alias Multipart.Part

  test "manual multipart values with nil boundary resolve to one stable boundary" do
    multipart = %Multipart{parts: [Part.form("name", "Ada")]}

    content_type = Multipart.content_type(multipart)
    headers = Encoder.headers(multipart)
    {encoded_content_type, body} = Encoder.encode(multipart)
    body_binary = IO.iodata_to_binary(body)

    assert [boundary_from_content_type] =
             Regex.run(~r/\Amultipart\/form-data; boundary=(.+)\z/, content_type,
               capture: :all_but_first
             )

    assert [boundary_from_headers] =
             Regex.run(
               ~r/\Amultipart\/form-data; boundary=(.+)\z/,
               headers |> List.keyfind("content-type", 0) |> elem(1),
               capture: :all_but_first
             )

    assert [boundary_from_encoded_content_type] =
             Regex.run(
               ~r/\Amultipart\/form-data; boundary=(.+)\z/,
               encoded_content_type,
               capture: :all_but_first
             )

    assert [boundary_from_body] =
             Regex.run(~r/\A--([^\r\n]+)\r\n/, body_binary, capture: :all_but_first)

    assert boundary_from_content_type == boundary_from_headers
    assert boundary_from_headers == boundary_from_encoded_content_type
    assert boundary_from_encoded_content_type == boundary_from_body
  end

  test "rejects invalid custom boundaries" do
    assert_raise ArgumentError, ~r/invalid multipart boundary/i, fn ->
      Multipart.new([], boundary: "bad\r\nboundary")
    end
  end
end
