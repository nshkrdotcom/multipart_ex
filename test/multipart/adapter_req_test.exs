defmodule Multipart.Adapter.ReqTest do
  use ExUnit.Case, async: true

  alias Multipart.Adapter.Req

  test "request_opts returns headers and body" do
    opts = Req.request_opts(%{name: "Ada"})

    assert is_list(opts)
    assert Enumerable.impl_for(opts[:body]) != nil
    refute Multipart.Part.iodata?(opts[:body])
    assert Enum.any?(opts[:headers], fn {key, _} -> key == "content-type" end)
  end

  test "step attaches body and headers" do
    step = Req.step(%{name: "Ada"})

    request = %{headers: [{"accept", "application/json"}]}
    updated = step.(request)

    assert Enumerable.impl_for(updated.body) != nil
    refute Multipart.Part.iodata?(updated.body)
    assert {"accept", "application/json"} in updated.headers
    assert Enum.any?(updated.headers, fn {key, _} -> key == "content-type" end)
  end
end
