defmodule Multipart do
  @moduledoc """
  Client-agnostic multipart/form-data builder with streaming support.

  Use `Multipart.from_form/2` to turn form data into parts, then call
  `Multipart.Encoder.encode/1` for the request body.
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
  @spec new([Part.t()], keyword()) :: t
  def new(parts \\ [], opts \\ []) do
    boundary = Keyword.get(opts, :boundary) || Boundary.generate()

    %__MODULE__{
      parts: parts,
      boundary: boundary,
      preamble: Keyword.get(opts, :preamble),
      epilogue: Keyword.get(opts, :epilogue)
    }
  end

  @doc """
  Build a multipart struct from form data.
  """
  @spec from_form(form(), keyword()) :: t
  def from_form(form, opts \\ []) do
    parts = Form.to_parts(form, opts)
    new(parts, opts)
  end

  @doc """
  Coerce a form, parts list, or multipart struct into a multipart.
  """
  @spec build(t() | form() | [Part.t()], keyword()) :: t
  def build(input, opts \\ [])

  def build(%__MODULE__{} = multipart, opts) do
    multipart
    |> maybe_put_boundary(opts)
    |> maybe_put(:preamble, Keyword.get(opts, :preamble))
    |> maybe_put(:epilogue, Keyword.get(opts, :epilogue))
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
  @spec encode(t() | form() | [Part.t()], keyword()) :: {binary(), iodata() | Enumerable.t()}
  def encode(input, opts \\ []) do
    input
    |> build(opts)
    |> Encoder.encode()
  end

  @doc """
  Return the computed content length for a multipart, or `:unknown`.
  """
  @spec content_length(t()) :: {:ok, non_neg_integer()} | :unknown
  def content_length(%__MODULE__{} = multipart), do: Encoder.content_length(multipart)

  @doc """
  Return the content type for a multipart.
  """
  @spec content_type(t()) :: binary()
  def content_type(%__MODULE__{} = multipart) do
    boundary = multipart.boundary || Boundary.generate()
    "multipart/form-data; boundary=#{boundary}"
  end

  defp maybe_put_boundary(%__MODULE__{boundary: nil} = multipart, opts) do
    boundary = Keyword.get(opts, :boundary) || Boundary.generate()
    %{multipart | boundary: boundary}
  end

  defp maybe_put_boundary(%__MODULE__{} = multipart, _opts), do: multipart

  defp maybe_put(%__MODULE__{} = multipart, _field, nil), do: multipart

  defp maybe_put(%__MODULE__{} = multipart, field, value) do
    Map.put(multipart, field, value)
  end
end
