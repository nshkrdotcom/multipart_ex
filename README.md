<p align="center">
  <img src="assets/multipart_ex.svg" alt="multipart_ex" width="400" />
</p>

# multipart_ex

Client-agnostic multipart/form-data builder with explicit file inputs, streaming
encoding, and flexible serialization strategies.

## Installation

Add `multipart_ex` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:multipart_ex, "~> 0.1.0"}
  ]
end
```

## Quick start

```elixir
form = %{
  "name" => "Ada",
  "avatar" => {:path, "/tmp/avatar.png"},
  "meta" => %{"tags" => ["engineer", "tester"]}
}

multipart = Multipart.from_form(form)
{content_type, body} = Multipart.Encoder.encode(multipart)

headers = Multipart.Encoder.headers(multipart)
# Send `headers` + `body` with your HTTP client.
```

## Explicit file inputs only

Bare strings are never treated as file paths. Use an explicit tuple:

```elixir
%{avatar: {:path, "/tmp/avatar.png"}}
%{avatar: {:content, File.read!("/tmp/avatar.png"), "avatar.png"}}
%{avatar: {"avatar.png", "raw-bytes", "image/png"}}
```

## Serialization strategies

`Multipart.Form.serialize/2` supports multiple key formats:

```elixir
Multipart.Form.serialize(%{user: %{name: "Sam"}}, strategy: :bracket)
# => [{"user[name]", "Sam"}]

Multipart.Form.serialize(%{user: %{name: "Sam"}}, strategy: :dot)
# => [{"user.name", "Sam"}]

Multipart.Form.serialize(%{user: %{name: "Sam"}}, strategy: :flat)
# => raises on nested structures
```

List handling for dot strategy:

```elixir
Multipart.Form.serialize(%{roles: ["admin", "staff"]},
  strategy: :dot,
  list_format: :index
)
# => [{"roles[0]", "admin"}, {"roles[1]", "staff"}]
```

Nil handling:

```elixir
Multipart.Form.serialize(%{name: nil, age: "10"}, nil: :skip)
Multipart.Form.serialize(%{name: nil, age: "10"}, nil: :empty)
```

## Streaming and content length

Multipart bodies stream whenever any part is stream-based. If all part sizes are
known, `Multipart.Encoder.content_length/1` returns `{:ok, length}`.

## MIME type inference

If the optional `mime` dependency is available, file parts infer a
`Content-Type` from the filename. Otherwise, `application/octet-stream` is used.

## Finch adapter

```elixir
{headers, body} = Multipart.Adapter.Finch.build(form)

Finch.build(:post, "https://example.com/upload", headers, body)
```

## Req adapter

```elixir
opts = Multipart.Adapter.Req.request_opts(form)
Req.post!("https://example.com/upload", opts)
```

Or attach as a request step:

```elixir
step = Multipart.Adapter.Req.step(form)
request = %{headers: []}
request = step.(request)
```

## Documentation

Run `mix docs` and open `doc/index.html`.
