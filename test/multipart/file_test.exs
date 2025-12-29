defmodule Multipart.FileTest do
  use ExUnit.Case, async: true

  alias Multipart.Form
  alias Multipart.Part

  setup do
    filename = "multipart_ex_#{System.unique_integer([:positive])}.unknownext"
    path = Path.join(System.tmp_dir!(), filename)
    File.write!(path, "hello")

    on_exit(fn ->
      File.rm(path)
    end)

    {:ok, path: path, filename: filename}
  end

  test "explicit path builds a file part with a stream body", %{path: path, filename: filename} do
    [part] = Form.to_parts(%{file: {:path, path}})

    assert part.params["name"] == "file"
    assert part.params["filename"] == filename
    assert part.size == 5
    assert Part.stream?(part)
    assert {"Content-Type", "application/octet-stream"} in part.headers
  end

  test "bare strings are treated as form fields, not paths", %{path: path} do
    [part] = Form.to_parts(%{note: path})

    assert part.params["name"] == "note"
    refute Map.has_key?(part.params, "filename")
    assert part.body == path
  end

  test "uses explicit content tuple and preserves headers" do
    [part] =
      Form.to_parts(%{
        upload: {"file.txt", "hello", "text/plain", [{"x-test", "1"}]}
      })

    assert part.params["name"] == "upload"
    assert part.params["filename"] == "file.txt"
    assert part.body == "hello"
    assert {"Content-Type", "text/plain"} in part.headers
    assert {"x-test", "1"} in part.headers
  end

  test "infers content type when MIME is available" do
    if Code.ensure_loaded?(MIME) and function_exported?(MIME, :from_path, 1) do
      [part] = Form.to_parts(%{upload: {:content, "hello", "photo.jpg"}})

      assert {"Content-Type", MIME.from_path("photo.jpg")} in part.headers
    else
      :ok
    end
  end
end
