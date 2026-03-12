# Serialization Guide

`Multipart.Form.serialize/2` turns nested form data into flat key/value pairs.

## Strategies

### `:bracket`

Best for servers that expect traditional multipart form notation:

```elixir
Multipart.Form.serialize(%{user: %{name: "Sam"}}, strategy: :bracket)
# => [{"user[name]", "Sam"}]
```

Lists use repeated bracket keys:

```elixir
Multipart.Form.serialize(%{tags: ["dev", "ops"]}, strategy: :bracket)
# => [{"tags[]", "dev"}, {"tags[]", "ops"}]
```

### `:dot`

Best for APIs that prefer dotted paths:

```elixir
Multipart.Form.serialize(%{user: %{name: "Sam"}}, strategy: :dot)
# => [{"user.name", "Sam"}]
```

Available list formats:

- `:repeat` produces `roles`, `roles`
- `:index` produces `roles[0]`, `roles[1]`
- `:dot_index` produces `roles.0`, `roles.1`

### `:flat`

Only allows top-level scalar values:

```elixir
Multipart.Form.serialize(%{name: "Sam"}, strategy: :flat)
# => [{"name", "Sam"}]
```

Nested maps and lists raise `ArgumentError`.

## Nil Handling

```elixir
Multipart.Form.serialize(%{name: nil}, nil: :skip)
# => []

Multipart.Form.serialize(%{name: nil}, nil: :empty)
# => [{"name", ""}]
```

## Ordered Pair Lists

If you pass an ordered pair list, the library preserves that order and keeps
duplicate keys:

```elixir
Multipart.Form.serialize([{"beta", "2"}, {"alpha", "1"}, {"beta", "3"}])
# => [{"beta", "2"}, {"alpha", "1"}, {"beta", "3"}]
```

Use this form when field order matters to the upstream service.

## Struct Values

Struct values are leaf values. This means:

- `%Multipart.Part{}` can be embedded directly in a form
- scalar structs like `Date` stay intact until part conversion
- structs are not expanded into their internal fields
