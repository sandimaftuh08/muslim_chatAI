defmodule MuslimChat.Markdown do
  @moduledoc """
  Renderer Markdown aman berbasis `EarmarkParser` AST.
  Seluruh HTML mentah di-escape agar bebas dari XSS, dan teks berbahasa Arab
  otomatis diberi atribut `dir="rtl"` agar nyaman dibaca.
  """

  alias Phoenix.HTML

  @arabic_regex ~r/[\x{0600}-\x{06FF}]/u

  def to_safe_html(nil), do: ""

  def to_safe_html(markdown) when is_binary(markdown) do
    case EarmarkParser.as_ast(markdown, gfm: true, breaks: true) do
      {:ok, ast, _warnings} -> render_nodes(ast)
      {:error, ast, _errors} -> render_nodes(ast)
    end
  end

  def contains_arabic?(text) when is_binary(text) do
    Regex.match?(@arabic_regex, text)
  end

  def contains_arabic?(_), do: false

  defp render_nodes(nodes) when is_list(nodes) do
    Enum.map_join(nodes, "", &render_node/1)
  end

  defp render_node(text) when is_binary(text) do
    text |> HTML.html_escape() |> HTML.safe_to_string()
  end

  defp render_node({:comment, _attrs, _children, _meta}), do: ""

  defp render_node({tag, attrs, children, _meta}) when is_binary(tag) do
    render_tag(tag, attrs || [], children || [])
  end

  defp render_node(_), do: ""

  defp render_tag("p", _attrs, children) do
    inner = render_nodes(children)
    dir_attr = if contains_arabic?(inner), do: ~s( dir="rtl"), else: ""
    "<p#{dir_attr} class=\"mc-md-p\">#{inner}</p>"
  end

  defp render_tag(tag, _attrs, children) when tag in ["h1", "h2", "h3", "h4", "h5", "h6"] do
    inner = render_nodes(children)
    "<#{tag} class=\"mc-md-heading\">#{inner}</#{tag}>"
  end

  defp render_tag("strong", _attrs, children), do: "<strong>#{render_nodes(children)}</strong>"
  defp render_tag("em", _attrs, children), do: "<em>#{render_nodes(children)}</em>"
  defp render_tag("del", _attrs, children), do: "<del>#{render_nodes(children)}</del>"

  defp render_tag("ul", _attrs, children),
    do: "<ul class=\"mc-md-ul\">#{render_nodes(children)}</ul>"

  defp render_tag("ol", _attrs, children),
    do: "<ol class=\"mc-md-ol\">#{render_nodes(children)}</ol>"

  defp render_tag("li", _attrs, children) do
    inner = render_nodes(children)
    dir_attr = if contains_arabic?(inner), do: ~s( dir="rtl"), else: ""
    "<li#{dir_attr}>#{inner}</li>"
  end

  defp render_tag("blockquote", _attrs, children) do
    inner = render_nodes(children)
    dir_attr = if contains_arabic?(inner), do: ~s( dir="rtl"), else: ""
    "<blockquote#{dir_attr} class=\"mc-md-quote\">#{inner}</blockquote>"
  end

  defp render_tag("pre", _attrs, children) do
    "<pre class=\"mc-md-pre\">#{render_nodes(children)}</pre>"
  end

  defp render_tag("code", attrs, children) do
    lang =
      attrs
      |> Enum.find_value(fn
        {"class", cls} -> cls
        _ -> nil
      end)
      |> sanitize_code_class()

    class_attr = if lang != "", do: ~s( class="#{lang}"), else: ~s( class="mc-md-code")
    "<code#{class_attr}>#{render_nodes(children)}</code>"
  end

  defp render_tag("a", attrs, children) do
    href =
      attrs
      |> Enum.find_value(fn
        {"href", val} -> val
        _ -> nil
      end)

    inner = render_nodes(children)

    if safe_href?(href) do
      escaped_href = href |> HTML.html_escape() |> HTML.safe_to_string()

      "<a href=\"#{escaped_href}\" target=\"_blank\" rel=\"noopener noreferrer\" class=\"mc-md-link\">#{inner}</a>"
    else
      inner
    end
  end

  defp render_tag("br", _attrs, _children), do: "<br />"
  defp render_tag("hr", _attrs, _children), do: "<hr class=\"mc-md-hr\" />"

  defp render_tag("table", _attrs, children),
    do:
      "<div class=\"overflow-x-auto\"><table class=\"mc-md-table\">#{render_nodes(children)}</table></div>"

  defp render_tag(tag, _attrs, children) when tag in ["thead", "tbody", "tr", "th", "td"] do
    "<#{tag}>#{render_nodes(children)}</#{tag}>"
  end

  # Tolak raw HTML tags (script, iframe, style, object, dll.)
  defp render_tag(_other, _attrs, children) do
    render_nodes(children)
  end

  defp safe_href?(href) when is_binary(href) do
    trimmed = String.trim(href)

    String.starts_with?(trimmed, "https://") or
      String.starts_with?(trimmed, "http://") or
      String.starts_with?(trimmed, "/")
  end

  defp safe_href?(_), do: false

  defp sanitize_code_class(nil), do: ""

  defp sanitize_code_class(cls) do
    cls
    |> String.split(~r/\s+/)
    |> Enum.filter(&Regex.match?(~r/^language-[a-zA-Z0-9_-]+$/, &1))
    |> Enum.join(" ")
  end
end
