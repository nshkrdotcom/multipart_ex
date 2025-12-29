defmodule Multipart.Boundary do
  @moduledoc false

  @spec generate() :: binary()
  def generate do
    "multipart_ex-" <> Base.encode16(:crypto.strong_rand_bytes(16), case: :lower)
  end
end
