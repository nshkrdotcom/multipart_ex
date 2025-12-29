defmodule Multipart.Part do
  @moduledoc """
  Represents a single multipart part with headers and body.
  """

  alias Multipart.Files

  defstruct body: nil,
            headers: [],
            disposition: "form-data",
            params: %{},
            size: nil

  @type headers :: [{binary(), binary()}]
  @type body :: iodata() | Enumerable.t()

  @type t :: %__MODULE__{
          body: body(),
          headers: headers(),
          disposition: binary(),
          params: map(),
          size: non_neg_integer() | nil
        }

  @doc """
  Build a form field part.
  """
  @spec form(binary(), term(), keyword()) :: t
  def form(name, value, opts \\ []) do
    body = normalize_body(value)
    headers = normalize_headers(Keyword.get(opts, :headers, []))

    %__MODULE__{
      body: body,
      headers: headers,
      params: %{"name" => to_string(name)},
      size: IO.iodata_length(body)
    }
  end

  @doc """
  Build a file part from a supported input.
  """
  @spec file(binary(), Files.file_input(), keyword()) :: t
  def file(name, input, opts \\ []) do
    Files.to_part(name, input, opts)
  end

  @doc """
  Return true when the part body is stream-like.
  """
  @spec stream?(t()) :: boolean()
  def stream?(%__MODULE__{body: body}) do
    not iodata?(body) and Enumerable.impl_for(body) != nil
  end

  @doc """
  Ensure a name parameter exists on the part.
  """
  @spec with_name(t(), binary()) :: t()
  def with_name(%__MODULE__{params: params} = part, name) do
    params = Map.put_new(params, "name", to_string(name))
    %{part | params: params}
  end

  @doc false
  @spec normalize_headers(headers()) :: headers()
  def normalize_headers(headers) do
    Enum.map(headers, fn {key, value} -> {to_string(key), to_string(value)} end)
  end

  @doc false
  @spec iodata?(term()) :: boolean()
  def iodata?(value) when is_binary(value), do: true
  def iodata?(value) when is_list(value), do: true
  def iodata?(_value), do: false

  defp normalize_body(value) when is_binary(value), do: value
  defp normalize_body(value) when is_list(value), do: value
  defp normalize_body(value), do: to_string(value)
end
