defmodule Multipart.Adapter.Finch do
  @moduledoc """
  Finch adapter for multipart bodies.

  Produces Finch-compatible headers plus a streaming body wrapper.
  """

  alias Multipart.Encoder

  @doc """
  Build Finch-ready headers and a streaming body.
  """
  @doc group: "Integration"
  @spec build(Multipart.t() | Multipart.form() | [Multipart.Part.t()], keyword()) ::
          {[{binary(), binary()}], {:stream, Enumerable.t()}}
  def build(input, opts \\ []) do
    multipart = Multipart.build(input, opts)
    {_, body} = Encoder.encode(multipart)

    headers = Encoder.headers(multipart)
    stream = Encoder.to_stream(body)

    {headers, {:stream, stream}}
  end
end
