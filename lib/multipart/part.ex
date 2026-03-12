defmodule Multipart.Part do
  @moduledoc """
  Represents a single multipart part with headers and body.

  Use `form/3` for regular fields and `file/3` for explicit file inputs.
  Header names, header values, disposition parameters, and inferred sizes are
  normalized so malformed manual parts are rejected before they reach the wire.
  """

  alias Multipart.Files

  @header_token_chars ~c"!#$%&'*+-.^_`|~0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
  @field_value_error "multipart header values cannot contain control characters"
  @param_value_error "multipart disposition parameters cannot contain control characters"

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
  @doc group: "Construction"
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
    |> normalize()
  end

  @doc """
  Build a file part from a supported input.
  """
  @doc group: "Construction"
  @spec file(binary(), Files.file_input(), keyword()) :: t
  def file(name, input, opts \\ []) do
    Files.to_part(name, input, opts)
  end

  @doc """
  Return true when the part body is stream-like.
  """
  @doc group: "Inspection"
  @spec stream?(t()) :: boolean()
  def stream?(%__MODULE__{body: body}) do
    not iodata?(body) and Enumerable.impl_for(body) != nil
  end

  @doc """
  Ensure a name parameter exists on the part.
  """
  @doc group: "Manipulation"
  @spec with_name(t(), binary()) :: t()
  def with_name(%__MODULE__{params: params} = part, name) do
    params = Map.put_new(params, "name", to_string(name))

    %{part | params: params}
    |> normalize()
  end

  @doc false
  @spec normalize(t()) :: t()
  def normalize(%__MODULE__{} = part) do
    %__MODULE__{
      part
      | disposition: normalize_disposition(part.disposition),
        headers: normalize_headers(part.headers),
        params: normalize_params(part.params),
        size: normalize_size(part.size, part.body)
    }
  end

  @doc false
  @spec normalize_headers(headers()) :: headers()
  def normalize_headers(headers) when is_list(headers) do
    Enum.map(headers, fn
      {key, value} ->
        {normalize_header_name(key), normalize_header_value(value)}

      invalid ->
        raise ArgumentError,
              "multipart headers must be {name, value} tuples, got: #{inspect(invalid)}"
    end)
  end

  @doc false
  @spec iodata?(term()) :: boolean()
  def iodata?(value) do
    IO.iodata_length(value)
    true
  rescue
    ArgumentError -> false
  end

  defp normalize_body(value) when is_binary(value), do: value

  defp normalize_body(value) when is_list(value) do
    if iodata?(value), do: value, else: to_string(value)
  end

  defp normalize_body(value), do: to_string(value)

  defp normalize_disposition(disposition) do
    disposition
    |> to_string()
    |> validate_header_name!("multipart disposition")
  end

  defp normalize_params(params) when is_map(params) do
    Enum.into(params, %{}, fn {key, value} ->
      {to_string(key), normalize_param_value(value)}
    end)
  end

  defp normalize_size(nil, body) do
    if iodata?(body) do
      IO.iodata_length(body)
    end
  end

  defp normalize_size(size, _body) when is_integer(size) and size >= 0, do: size

  defp normalize_size(size, _body) do
    raise ArgumentError,
          "multipart part size must be a non-negative integer or nil, got: #{inspect(size)}"
  end

  defp normalize_header_name(name) do
    name
    |> to_string()
    |> validate_header_name!("multipart header name")
  end

  defp validate_header_name!(name, label) do
    cond do
      name == "" ->
        raise ArgumentError, "#{label} cannot be empty"

      Enum.all?(String.to_charlist(name), &(&1 in @header_token_chars)) ->
        name

      true ->
        raise ArgumentError, "#{label} contains invalid characters: #{inspect(name)}"
    end
  end

  defp normalize_header_value(value) do
    value
    |> to_string()
    |> validate_visible_text!(@field_value_error)
  end

  defp normalize_param_value(nil), do: nil

  defp normalize_param_value(value) do
    value
    |> to_string()
    |> validate_visible_text!(@param_value_error)
  end

  defp validate_visible_text!(value, message) do
    if String.contains?(value, ["\r", "\n"]) or contains_control_character?(value) do
      raise ArgumentError, "#{message}: #{inspect(value)}"
    else
      value
    end
  end

  defp contains_control_character?(value) do
    value
    |> String.to_charlist()
    |> Enum.any?(fn
      char when char in [9] -> false
      char when char < 32 -> true
      127 -> true
      _char -> false
    end)
  end
end
