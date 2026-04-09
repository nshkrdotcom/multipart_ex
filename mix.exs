defmodule Multipart.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/nshkrdotcom/multipart_ex"

  def project do
    [
      app: :multipart_ex,
      version: @version,
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      docs: docs(),
      description: description(),
      package: package(),
      name: "MultipartEx",
      source_url: @source_url,
      homepage_url: @source_url,
      preferred_cli_env: [
        credo: :test,
        dialyzer: :dev
      ]
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:crypto, :logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:mime, "~> 2.0", optional: true},
      {:ex_doc, "~> 0.40", only: :dev, runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev], runtime: false}
    ]
  end

  defp description do
    """
    Client-agnostic multipart/form-data builder with explicit file handling and streaming encoding.
    Safe, predictable file inputs and configurable serialization strategies for complex forms.
    Adapters for common HTTP clients provided without coupling the core to any specific client.
    """
  end

  defp package do
    [
      name: "multipart_ex",
      description: description(),
      licenses: ["Apache-2.0"],
      links: %{
        "GitHub" => @source_url,
        "HexDocs" => "https://hexdocs.pm/multipart_ex",
        "Changelog" => "#{@source_url}/blob/master/CHANGELOG.md"
      },
      files: ~w(lib assets CHANGELOG.md README.md mix.exs LICENSE guides),
      maintainers: ["nshkrdotcom"]
    ]
  end

  defp docs do
    [
      main: "readme",
      name: "MultipartEx",
      source_ref: "v#{@version}",
      source_url: @source_url,
      homepage_url: @source_url,
      logo: "assets/multipart_ex.svg",
      assets: %{"assets" => "assets"},
      extras: docs_extras(),
      groups_for_extras: [
        "Getting Started": ["README.md"],
        Guides: Path.wildcard("guides/*.md"),
        "Release Notes": ["CHANGELOG.md"]
      ],
      groups_for_modules: [
        "Core API": [
          Multipart,
          Multipart.Form,
          Multipart.Part,
          Multipart.Files,
          Multipart.Encoder
        ],
        Adapters: ~r/^Multipart\.Adapter\./
      ],
      nest_modules_by_prefix: [Multipart.Adapter]
    ]
  end

  defp docs_extras do
    [
      "README.md",
      "guides/serialization.md",
      "guides/security.md",
      "guides/adapters.md",
      "guides/release.md",
      "CHANGELOG.md"
    ]
  end
end
