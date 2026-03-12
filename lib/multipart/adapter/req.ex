defmodule Multipart.Adapter.Req do
  @moduledoc """
  Req adapter helpers for multipart bodies.

  Produces request options or mutates a request struct/map with multipart
  headers and a streaming body.
  """

  alias Multipart.Encoder

  @doc """
  Build Req request options with multipart headers and body.
  """
  @doc group: "Integration"
  @spec request_opts(Multipart.t() | Multipart.form() | [Multipart.Part.t()], keyword()) ::
          keyword()
  def request_opts(input, opts \\ []) do
    multipart = Multipart.build(input, opts)
    {_, body} = Encoder.encode(multipart)

    [
      body: Encoder.to_stream(body),
      headers: Encoder.headers(multipart)
    ]
  end

  @doc """
  Return a request step that attaches multipart headers and body.
  """
  @doc group: "Integration"
  @spec step(Multipart.t() | Multipart.form() | [Multipart.Part.t()], keyword()) ::
          (map() -> map())
  def step(input, opts \\ []) do
    fn request -> attach(request, input, opts) end
  end

  @doc """
  Attach multipart headers and body to a request map or struct.
  """
  @doc group: "Integration"
  @spec attach(map(), Multipart.t() | Multipart.form() | [Multipart.Part.t()], keyword()) :: map()
  def attach(request, input, opts \\ []) do
    request_opts = request_opts(input, opts)
    headers = Keyword.fetch!(request_opts, :headers)
    body = Keyword.fetch!(request_opts, :body)

    request
    |> put_headers(headers)
    |> Map.put(:body, body)
  end

  defp put_headers(request, headers) do
    existing = Map.get(request, :headers, [])
    merged = merge_headers(existing, headers)
    Map.put(request, :headers, merged)
  end

  defp merge_headers(existing, new_headers) do
    new_keys =
      new_headers
      |> Enum.map(fn {key, _value} -> normalize_header(key) end)
      |> MapSet.new()

    existing
    |> Enum.reject(fn {key, _value} -> MapSet.member?(new_keys, normalize_header(key)) end)
    |> Kernel.++(new_headers)
  end

  defp normalize_header(header), do: header |> to_string() |> String.downcase()
end
