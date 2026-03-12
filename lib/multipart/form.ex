defmodule Multipart.Form do
  @moduledoc """
  Serialize nested form data into flat key/value pairs.

  Maps are flattened deterministically by key. Ordered pair lists are preserved
  as given, which keeps duplicate keys and their relative order intact.

  Struct values are treated as leaf values. `%Multipart.Part{}` values stay
  intact so they can be embedded directly inside a form and converted later by
  `to_parts/2`.
  """

  alias Multipart.Part

  @type strategy :: :bracket | :dot | :flat
  @type list_format :: :repeat | :index | :dot_index
  @type nil_mode :: :skip | :empty

  @doc """
  Serialize a map or keyword list into flat key/value pairs.

  ## Options

    * `:strategy` - `:bracket` (default), `:dot`, or `:flat`
    * `:list_format` - `:repeat` (default), `:index`, or `:dot_index` (dot only)
    * `:nil` - `:skip` (default) or `:empty`
  """
  @doc group: "Serialization"
  @spec serialize(map() | keyword() | [{term(), term()}], keyword()) :: [{binary(), term()}]
  def serialize(form, opts \\ []) do
    options = normalize_options(opts)

    form
    |> normalize_form()
    |> Enum.flat_map(fn {key, value} -> serialize_value(to_string(key), value, options) end)
  end

  @doc """
  Convert a form into multipart parts.
  """
  @doc group: "Construction"
  @spec to_parts(map() | keyword() | [{term(), term()}], keyword()) :: [Part.t()]
  def to_parts(form, opts \\ []) do
    form
    |> serialize(opts)
    |> Enum.flat_map(fn {key, value} ->
      case value do
        %Part{} = part ->
          [Part.with_name(part, key)]

        {:path, _path} ->
          [Part.file(key, value, opts)]

        {:content, _content, _filename} ->
          [Part.file(key, value, opts)]

        {filename, content} when is_binary(filename) ->
          [Part.file(key, {filename, content}, opts)]

        {filename, content, content_type} when is_binary(filename) ->
          [Part.file(key, {filename, content, content_type}, opts)]

        {filename, content, content_type, headers} when is_binary(filename) ->
          [Part.file(key, {filename, content, content_type, headers}, opts)]

        _ ->
          [Part.form(key, value)]
      end
    end)
  end

  defp serialize_value(_key, nil, %{nil_mode: :skip}), do: []
  defp serialize_value(key, nil, %{nil_mode: :empty}), do: [{key, ""}]
  defp serialize_value(key, %Part{} = value, _options), do: [{key, value}]
  defp serialize_value(key, %{__struct__: _} = value, _options), do: [{key, value}]

  defp serialize_value(key, value, %{strategy: :flat}) when is_map(value) or is_list(value) do
    raise ArgumentError,
          "flat serialization does not allow nested maps or lists (key: #{inspect(key)})"
  end

  defp serialize_value(key, value, options) when is_map(value) do
    value
    |> Map.to_list()
    |> Enum.sort_by(fn {subkey, _} -> to_string(subkey) end)
    |> Enum.flat_map(fn {subkey, subvalue} ->
      joined_key = join_key(key, to_string(subkey), options.strategy)
      serialize_value(joined_key, subvalue, options)
    end)
  end

  defp serialize_value(key, value, options) when is_list(value) do
    Enum.with_index(value)
    |> Enum.flat_map(fn {item, index} ->
      list_key = list_key(key, index, options)
      serialize_value(list_key, item, options)
    end)
  end

  defp serialize_value(key, value, _options), do: [{key, value}]

  defp join_key(prefix, key, :bracket), do: prefix <> "[" <> key <> "]"
  defp join_key(prefix, key, :dot), do: prefix <> "." <> key

  defp join_key(_prefix, _key, :flat) do
    raise ArgumentError, "flat serialization does not allow nested structures"
  end

  defp list_key(key, _index, %{strategy: :bracket}), do: key <> "[]"

  defp list_key(key, _index, %{strategy: :dot, list_format: :repeat}), do: key
  defp list_key(key, index, %{strategy: :dot, list_format: :index}), do: "#{key}[#{index}]"
  defp list_key(key, index, %{strategy: :dot, list_format: :dot_index}), do: "#{key}.#{index}"

  defp list_key(_key, _index, %{strategy: :flat}) do
    raise ArgumentError, "flat serialization does not allow nested lists"
  end

  defp normalize_options(opts) do
    %{
      strategy: Keyword.get(opts, :strategy, :bracket),
      list_format: Keyword.get(opts, :list_format, :repeat),
      nil_mode: Keyword.get(opts, nil, :skip)
    }
  end

  defp normalize_form(%{__struct__: module}) do
    raise ArgumentError, "form must be a map or keyword list, got struct: #{inspect(module)}"
  end

  defp normalize_form(form) when is_map(form) do
    form
    |> Map.to_list()
    |> Enum.sort_by(fn {key, _value} -> to_string(key) end)
  end

  defp normalize_form(form) when is_list(form) do
    if Enum.all?(form, &match?({_, _}, &1)) do
      form
    else
      raise ArgumentError, "form must be a map or keyword list"
    end
  end

  defp normalize_form(_form) do
    raise ArgumentError, "form must be a map or keyword list"
  end
end
