defmodule Multipart.Encoder do
  @moduledoc """
  Multipart encoder with streaming support.

  Encoding validates and normalizes parts before emitting the payload so
  manually-built structs follow the same safety rules as generated ones.
  """

  alias Multipart.Part

  @crlf "\r\n"

  @type body :: iodata() | Enumerable.t()

  @doc """
  Encode a multipart into `{content_type, body}`.
  """
  @doc group: "Encoding"
  @spec encode(Multipart.t()) :: {binary(), body()}
  def encode(%Multipart{} = multipart) do
    multipart = Multipart.build(multipart)
    boundary = multipart.boundary
    content_type = "multipart/form-data; boundary=#{boundary}"

    body =
      if stream_required?(multipart.parts) do
        encode_stream(multipart, boundary)
      else
        encode_iodata(multipart, boundary)
      end

    {content_type, body}
  end

  @doc """
  Return the content length when all part sizes are known.
  """
  @doc group: "Inspection"
  @spec content_length(Multipart.t()) :: {:ok, non_neg_integer()} | :unknown
  def content_length(%Multipart{} = multipart) do
    multipart = Multipart.build(multipart)
    boundary = multipart.boundary

    with {:ok, parts_len} <- parts_length(multipart.parts, boundary),
         {:ok, preamble_len} <- preamble_length(multipart.preamble),
         {:ok, epilogue_len} <- epilogue_length(multipart.epilogue),
         {:ok, closing_len} <- closing_length(boundary) do
      {:ok, preamble_len + parts_len + closing_len + epilogue_len}
    end
  end

  @doc """
  Build request headers for a multipart body.
  """
  @doc group: "Headers"
  @spec headers(Multipart.t()) :: [{binary(), binary()}]
  def headers(%Multipart{} = multipart) do
    multipart = Multipart.build(multipart)
    content_type = "multipart/form-data; boundary=#{multipart.boundary}"

    headers = [{"content-type", content_type}]

    case content_length(multipart) do
      {:ok, length} ->
        headers ++ [{"content-length", Integer.to_string(length)}]

      :unknown ->
        headers
    end
  end

  @doc """
  Normalize iodata or stream bodies into a stream.
  """
  @doc group: "Encoding"
  @spec to_stream(body()) :: Enumerable.t()
  def to_stream(body) do
    cond do
      is_struct(body, Stream) ->
        body

      Part.iodata?(body) ->
        Stream.concat([[body]])

      Enumerable.impl_for(body) != nil ->
        Stream.concat([body])

      true ->
        Stream.concat([[to_string(body)]])
    end
  end

  defp stream_required?(parts) do
    Enum.any?(parts, &Part.stream?/1)
  end

  defp encode_iodata(%Multipart{} = multipart, boundary) do
    preamble = preamble_segment(multipart.preamble)
    epilogue = epilogue_segment(multipart.epilogue)

    parts = Enum.map(multipart.parts, &part_iodata(&1, boundary))

    preamble ++ parts ++ [closing(boundary)] ++ epilogue
  end

  defp encode_stream(%Multipart{} = multipart, boundary) do
    streams =
      [preamble_stream(multipart.preamble)] ++
        Enum.map(multipart.parts, &part_stream(&1, boundary)) ++
        [closing_stream(boundary), epilogue_stream(multipart.epilogue)]

    Stream.concat(streams)
  end

  defp part_iodata(part, boundary) do
    [part_prefix(part, boundary), part.body, @crlf]
  end

  defp part_stream(part, boundary) do
    prefix = IO.iodata_to_binary(part_prefix(part, boundary))
    suffix = @crlf

    Stream.concat([[prefix], to_stream(part.body), [suffix]])
  end

  defp part_prefix(part, boundary) do
    ["--", boundary, @crlf, headers_iodata(part), @crlf]
  end

  defp headers_iodata(%Part{} = part) do
    headers = [{"Content-Disposition", format_disposition(part)} | part.headers]

    headers
    |> Enum.reject(fn {_key, value} -> is_nil(value) end)
    |> Enum.map(fn {key, value} ->
      [to_string(key), ": ", to_string(value), @crlf]
    end)
  end

  defp format_disposition(%Part{disposition: disposition, params: params}) do
    params =
      params
      |> Enum.map(fn {key, value} -> {to_string(key), value} end)
      |> Enum.reject(fn {_key, value} -> is_nil(value) end)
      |> Enum.sort_by(fn {key, _value} -> key end)

    param_string =
      Enum.map_join(params, "; ", fn {key, value} ->
        "#{key}=\"#{escape_param(value)}\""
      end)

    if param_string == "" do
      disposition
    else
      disposition <> "; " <> param_string
    end
  end

  defp escape_param(value) do
    value
    |> to_string()
    |> String.replace("\\", "\\\\")
    |> String.replace("\"", "\\\"")
  end

  defp closing(boundary), do: ["--", boundary, "--", @crlf]
  defp closing_stream(boundary), do: [IO.iodata_to_binary(closing(boundary))]

  defp preamble_segment(nil), do: []
  defp preamble_segment(preamble), do: [preamble, @crlf]

  defp epilogue_segment(nil), do: []
  defp epilogue_segment(epilogue), do: [epilogue]

  defp preamble_stream(nil), do: []
  defp preamble_stream(preamble), do: [IO.iodata_to_binary([preamble, @crlf])]

  defp epilogue_stream(nil), do: []
  defp epilogue_stream(epilogue), do: [IO.iodata_to_binary([epilogue])]

  defp parts_length(parts, boundary) do
    Enum.reduce_while(parts, {:ok, 0}, fn part, {:ok, acc} ->
      prefix_len = IO.iodata_length(part_prefix(part, boundary))

      case part_body_length(part) do
        {:ok, body_len} ->
          {:cont, {:ok, acc + prefix_len + body_len + byte_size(@crlf)}}

        :unknown ->
          {:halt, :unknown}
      end
    end)
  end

  defp part_body_length(%Part{size: size}) when is_integer(size), do: {:ok, size}

  defp part_body_length(%Part{body: body}) do
    if Part.iodata?(body) do
      {:ok, IO.iodata_length(body)}
    else
      :unknown
    end
  end

  defp preamble_length(nil), do: {:ok, 0}
  defp preamble_length(preamble), do: {:ok, IO.iodata_length([preamble, @crlf])}

  defp epilogue_length(nil), do: {:ok, 0}
  defp epilogue_length(epilogue), do: {:ok, IO.iodata_length([epilogue])}

  defp closing_length(boundary), do: {:ok, IO.iodata_length(closing(boundary))}
end
