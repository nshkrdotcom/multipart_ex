# Security Guide

`multipart_ex` applies a conservative validation model to multipart metadata.

## Header Injection Protection

The library rejects control characters in:

- multipart part header names
- multipart part header values
- `Content-Disposition` parameters such as `name` and `filename`
- multipart boundaries

This prevents malicious values from breaking out of a header line and injecting
additional multipart headers.

## Explicit Files Only

Strings are always treated as field values, never as file paths. Files must be
declared explicitly with tuples such as `{:path, path}` or `{filename, content}`.

This avoids accidental file uploads caused by ambiguous input.

## Boundary Rules

Boundaries are validated against a conservative RFC 2046-safe character set and
must be 70 bytes or fewer.

If a manually-built `%Multipart{}` omits the boundary, the library derives a
stable boundary from the struct so `content_type/1`, `headers/1`, and `encode/1`
all stay in sync.

## Manual Structs

Manual `%Multipart{}` and `%Multipart.Part{}` structs are supported, but they
go through the same validation path as generated forms during `Multipart.build/2`
and `Multipart.Encoder.encode/1`.
