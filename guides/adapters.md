# Adapter Guide

`multipart_ex` keeps the multipart builder separate from any specific HTTP
client. Adapters convert the core representation into shapes expected by common
clients.

## Finch

```elixir
form = %{
  "name" => "Ada",
  "avatar" => {:path, "/tmp/avatar.png"}
}

{headers, {:stream, body}} = Multipart.Adapter.Finch.build(form)
request = Finch.build(:post, "https://example.com/upload", headers, body)
```

The Finch adapter always returns a streaming body wrapper.

## Req

```elixir
form = %{
  "name" => "Ada",
  "avatar" => {:path, "/tmp/avatar.png"}
}

opts = Multipart.Adapter.Req.request_opts(form)
Req.post!("https://example.com/upload", opts)
```

You can also attach multipart data to an existing request map or struct:

```elixir
request = %{headers: [{"accept", "application/json"}]}
request = Multipart.Adapter.Req.attach(request, form)
```

Or build a reusable request step:

```elixir
step = Multipart.Adapter.Req.step(form)
request = step.(%{headers: []})
```

## Writing Your Own Adapter

The core API needed for most adapters is:

- `Multipart.build/2`
- `Multipart.Encoder.encode/1`
- `Multipart.Encoder.headers/1`
- `Multipart.Encoder.to_stream/1`

This lets you target other clients without coupling the library itself to any
specific transport.
