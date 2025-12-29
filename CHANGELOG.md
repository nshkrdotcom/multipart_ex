# Changelog

All notable changes to this project will be documented in this file.

## 0.1.0 - 2025-12-27
### Added
- Client-agnostic multipart/form-data builder with streaming support.
- Explicit file inputs (`{:path, path}` and `{:content, content, filename}`) with no implicit path detection.
- Serialization strategies (`:bracket`, `:dot`, `:flat`) with configurable list and nil handling.
- Optional MIME type inference when `mime` is available; default to `application/octet-stream`.
- Finch and Req adapters for request headers and bodies.
