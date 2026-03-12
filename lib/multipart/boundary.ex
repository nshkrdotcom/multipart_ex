defmodule Multipart.Boundary do
  @moduledoc false

  @prefix "multipart_ex-"
  @max_length 70
  @phash_range 4_294_967_296
  @boundary_chars ~c"'()+_,-./:=?0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"

  @spec generate() :: binary()
  def generate do
    validate!(@prefix <> Base.encode16(:crypto.strong_rand_bytes(16), case: :lower))
  end

  @spec resolve(binary() | nil, term()) :: binary()
  def resolve(nil, seed), do: from_term(seed)
  def resolve(boundary, _seed), do: validate!(boundary)

  @spec validate!(term()) :: binary()
  def validate!(boundary) do
    boundary = to_string(boundary)

    cond do
      boundary == "" ->
        raise ArgumentError, "invalid multipart boundary: cannot be empty"

      byte_size(boundary) > @max_length ->
        raise ArgumentError,
              "invalid multipart boundary: must be #{@max_length} bytes or fewer"

      Enum.all?(String.to_charlist(boundary), &(&1 in @boundary_chars)) ->
        boundary

      true ->
        raise ArgumentError,
              "invalid multipart boundary: only RFC 2046 token characters are supported"
    end
  end

  defp from_term(term) do
    suffix =
      0..3
      |> Enum.map_join(fn salt ->
        term
        |> then(&:erlang.phash2({salt, &1}, @phash_range))
        |> Integer.to_string(16)
        |> String.pad_leading(8, "0")
      end)

    validate!(@prefix <> suffix)
  end
end
