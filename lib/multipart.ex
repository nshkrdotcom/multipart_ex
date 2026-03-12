defmodule Multipart do
  @moduledoc """
  Client-agnostic multipart/form-data builder with streaming support.

  `Multipart` keeps the core API independent from any HTTP client. You can:

    * build multipart payloads from plain forms with `from_form/2`
    * assemble `%Multipart{}` and `%Multipart.Part{}` structs manually when you need
      full control
    * encode the result into iodata or a stream with `encode/2`

  Boundaries are validated and, when omitted on manually-built structs, resolved
  deterministically so repeated calls to `content_type/1`, `content_length/1`,
  and `Multipart.Encoder.encode/1` all describe the same payload.
  """

  alias Multipart.Boundary
  alias Multipart.Encoder
  alias Multipart.Form
  alias Multipart.Part

  defstruct parts: [],
            boundary: nil,
            preamble: nil,
            epilogue: nil

  @type t :: %__MODULE__{
          parts: [Part.t()],
          boundary: binary() | nil,
          preamble: iodata() | nil,
          epilogue: iodata() | nil
        }

  @type form :: map() | keyword() | [{term(), term()}]

  @doc """
  Build a multipart struct from a list of parts.
  """
  @doc group: "Construction"
  @spec new([Part.t()], keyword()) :: t
  def new(parts \\ [], opts \\ []) do
    boundary =
      case Keyword.get(opts, :boundary) do
        nil -> Boundary.generate()
        boundary -> Boundary.validate!(boundary)
      end

    %__MODULE__{
      parts: normalize_parts(parts),
      boundary: boundary,
      preamble: Keyword.get(opts, :preamble),
      epilogue: Keyword.get(opts, :epilogue)
    }
  end

  @doc """
  Build a multipart struct from form data.
  """
  @doc group: "Construction"
  @spec from_form(form(), keyword()) :: t
  def from_form(form, opts \\ []) do
    parts = Form.to_parts(form, opts)
    new(parts, opts)
  end

  @doc """
  Coerce a form, parts list, or multipart struct into a multipart.
  """
  @doc group: "Construction"
  @spec build(t() | form() | [Part.t()], keyword()) :: t
  def build(input, opts \\ [])

  def build(%__MODULE__{} = multipart, opts) do
    multipart
    |> maybe_put(:preamble, Keyword.get(opts, :preamble))
    |> maybe_put(:epilogue, Keyword.get(opts, :epilogue))
    |> normalize_parts_field()
    |> put_boundary(opts)
  end

  def build(parts, opts) when is_list(parts) do
    if Enum.all?(parts, &match?(%Part{}, &1)) do
      new(parts, opts)
    else
      from_form(parts, opts)
    end
  end

  def build(form, opts), do: from_form(form, opts)

  @doc """
  Encode a form or multipart into a `{content_type, body}` tuple.
  """
  @doc group: "Encoding"
  @spec encode(t() | form() | [Part.t()], keyword()) :: {binary(), iodata() | Enumerable.t()}
  def encode(input, opts \\ []) do
    input
    |> build(opts)
    |> Encoder.encode()
  end

  @doc """
  Return the computed content length for a multipart, or `:unknown`.
  """
  @doc group: "Inspection"
  @spec content_length(t()) :: {:ok, non_neg_integer()} | :unknown
  def content_length(%__MODULE__{} = multipart), do: Encoder.content_length(multipart)

  @doc """
  Return the content type for a multipart.
  """
  @doc group: "Inspection"
  @spec content_type(t()) :: binary()
  def content_type(%__MODULE__{} = multipart) do
    multipart = build(multipart)
    "multipart/form-data; boundary=#{multipart.boundary}"
  end

  defp maybe_put(%__MODULE__{} = multipart, _field, nil), do: multipart

  defp maybe_put(%__MODULE__{} = multipart, field, value) do
    Map.put(multipart, field, value)
  end

  defp normalize_parts_field(%__MODULE__{} = multipart) do
    %{multipart | parts: normalize_parts(multipart.parts)}
  end

  defp normalize_parts(parts) do
    Enum.map(parts, &Part.normalize/1)
  end

  defp put_boundary(%__MODULE__{} = multipart, opts) do
    boundary =
      case Keyword.fetch(opts, :boundary) do
        {:ok, nil} -> multipart.boundary
        {:ok, boundary} -> boundary
        :error -> multipart.boundary
      end
      |> Boundary.resolve(multipart)

    %{multipart | boundary: boundary}
  end
end
