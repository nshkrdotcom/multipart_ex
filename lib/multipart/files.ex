defmodule Multipart.Files do
  @moduledoc """
  File normalization helpers for multipart form parts.

  This module powers `Multipart.Part.file/3` and normalizes explicit file inputs
  such as `{:path, path}` and `{filename, content}` into validated parts.
  """

  alias Multipart.Part

  @type file_input ::
          {:path, Path.t()}
          | {:content, iodata() | Enumerable.t(), binary()}
          | {binary(), iodata() | Enumerable.t()}
          | {binary(), iodata() | Enumerable.t(), binary()}
          | {binary(), iodata() | Enumerable.t(), binary(), Part.headers()}

  @default_chunk_size 64_000
  @default_content_type "application/octet-stream"

  @doc """
  Normalize supported file inputs into a multipart part.
  """
  @doc group: "Construction"
  @spec to_part(binary(), file_input(), keyword()) :: Part.t()
  def to_part(name, input, opts \\ []) do
    case input do
      {:path, path} ->
        from_path(name, path, opts)

      {:content, content, filename} ->
        from_content(name, filename, content, opts)

      {filename, content} ->
        from_content(name, filename, content, opts)

      {filename, content, content_type} ->
        from_content(name, filename, content, Keyword.put(opts, :content_type, content_type))

      {filename, content, content_type, headers} ->
        opts = opts |> Keyword.put(:content_type, content_type) |> Keyword.put(:headers, headers)
        from_content(name, filename, content, opts)

      _ ->
        raise ArgumentError, "unsupported file input: #{inspect(input)}"
    end
  end

  @doc """
  Infer a content type from a filename when `mime` is available.
  """
  @doc group: "Inspection"
  @spec infer_content_type(binary()) :: binary()
  def infer_content_type(filename) do
    if Code.ensure_loaded?(MIME) and function_exported?(MIME, :from_path, 1) do
      MIME.from_path(filename)
    else
      @default_content_type
    end
  end

  defp from_path(name, path, opts) do
    filename = Path.basename(path)
    chunk_size = Keyword.get(opts, :chunk_size, @default_chunk_size)
    stream = File.stream!(path, chunk_size, [])
    size = File.stat!(path).size

    content_type = Keyword.get(opts, :content_type) || infer_content_type(filename)
    headers = Keyword.get(opts, :headers, [])

    build_part(name, filename, stream, size, content_type, headers)
  end

  defp from_content(name, filename, content, opts) do
    content_type = Keyword.get(opts, :content_type) || infer_content_type(filename)
    headers = Keyword.get(opts, :headers, [])

    {body, size} = normalize_body(content, opts)

    build_part(name, filename, body, size, content_type, headers)
  end

  defp normalize_body(content, opts) do
    cond do
      Part.iodata?(content) ->
        {content, IO.iodata_length(content)}

      Enumerable.impl_for(content) != nil ->
        {content, Keyword.get(opts, :size)}

      true ->
        body = to_string(content)
        {body, byte_size(body)}
    end
  end

  defp build_part(name, filename, body, size, content_type, headers) do
    headers = Part.normalize_headers(headers)

    headers =
      if has_header?(headers, "content-type") do
        headers
      else
        [{"Content-Type", content_type} | headers]
      end

    %Part{
      body: body,
      headers: headers,
      params: %{"name" => to_string(name), "filename" => to_string(filename)},
      size: size
    }
    |> Part.normalize()
  end

  defp has_header?(headers, name) do
    name = String.downcase(name)

    Enum.any?(headers, fn {header, _value} ->
      String.downcase(to_string(header)) == name
    end)
  end
end
