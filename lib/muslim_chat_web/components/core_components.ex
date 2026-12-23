defmodule MuslimChatWeb.CoreComponents do
  @moduledoc """
  Komponen UI dasar MUSLIM CHAT berbasis Tailwind CSS dan token warna Islamic Modern Green.
  """
  use Phoenix.Component
  use Gettext, backend: MuslimChatWeb.Gettext

  alias Phoenix.LiveView.JS

  @doc """
  Logo resmi MUSLIM CHAT (simbol geometris Islami minimalis + wordmark).
  """
  attr :size, :string, default: "md", values: ~w(sm md lg)
  attr :show_tagline, :boolean, default: false
  attr :class, :string, default: ""

  def brand_logo(assigns) do
    sizes = %{
      "sm" => %{icon: "size-8", title: "text-sm", tag: "text-[10px]"},
      "md" => %{icon: "size-9", title: "text-base", tag: "text-[11px]"},
      "lg" => %{icon: "size-11", title: "text-xl", tag: "text-xs"}
    }

    assigns = assign(assigns, :sz, Map.fetch!(sizes, assigns.size))

    ~H"""
    <div class={["inline-flex items-center gap-2.5 select-none", @class]}>
      <img
        src="/images/logo.svg"
        alt="Logo MUSLIM CHAT"
        class={[@sz.icon, "shrink-0 rounded-xl shadow-sm"]}
      />
      <div class="leading-tight">
        <div class={[@sz.title, "font-bold tracking-wide mc-text flex items-center gap-1.5"]}>
          <span>MUSLIM</span>
          <span class="text-[#A7F3D0] dark:text-[#A7F3D0] [.mc-light_&]:text-[#087A50]">CHAT</span>
        </div>
        <p :if={@show_tagline} class={[@sz.tag, "mc-gold font-medium tracking-wider uppercase"]}>
          Your Intelligent Islamic Assistant
        </p>
      </div>
    </div>
    """
  end

  @doc """
  Renders flash notices.
  """
  attr :id, :string, doc: "the optional id of flash container"
  attr :flash, :map, default: %{}, doc: "the map of flash messages to display"
  attr :title, :string, default: nil
  attr :kind, :atom, values: [:info, :error], doc: "used for styling and flash lookup"
  attr :rest, :global, doc: "the arbitrary HTML attributes to add to the flash container"

  slot :inner_block, doc: "the optional inner block that renders the flash message"

  def flash(assigns) do
    assigns = assign_new(assigns, :id, fn -> "flash-#{assigns.kind}" end)

    ~H"""
    <div
      :if={msg = render_slot(@inner_block) || Phoenix.Flash.get(@flash, @kind)}
      id={@id}
      phx-click={JS.push("lv:clear-flash", value: %{key: @kind}) |> hide("##{@id}")}
      role="alert"
      class="fixed top-4 right-4 z-50 max-w-sm w-[calc(100vw-2rem)]"
      {@rest}
    >
      <div class={[
        "flex items-start gap-3 rounded-xl border px-4 py-3 shadow-lg backdrop-blur-md text-sm cursor-pointer",
        @kind == :info && "mc-surface border-[var(--mc-border-strong)] mc-text",
        @kind == :error && "bg-[var(--mc-danger-bg)] border-red-500/40 text-[var(--mc-danger-text)]"
      ]}>
        <.icon
          :if={@kind == :info}
          name="hero-information-circle"
          class="size-5 shrink-0 mc-mint mt-0.5"
        />
        <.icon
          :if={@kind == :error}
          name="hero-exclamation-circle"
          class="size-5 shrink-0 text-red-400 mt-0.5"
        />
        <div class="flex-1 min-w-0">
          <p :if={@title} class="font-semibold mb-0.5">{@title}</p>
          <p class="break-words">{msg}</p>
        </div>
        <button
          type="button"
          class="opacity-70 hover:opacity-100 cursor-pointer"
          aria-label={gettext("close")}
        >
          <.icon name="hero-x-mark" class="size-4" />
        </button>
      </div>
    </div>
    """
  end

  @doc """
  Renders a button with navigation support.
  """
  attr :rest, :global,
    include: ~w(href navigate patch method download name value disabled form type)

  attr :class, :any, default: nil
  attr :variant, :string, default: "primary", values: ~w(primary secondary ghost danger)
  slot :inner_block, required: true

  def button(%{rest: rest} = assigns) do
    variants = %{
      "primary" =>
        "mc-btn-primary font-semibold px-4 py-2.5 rounded-xl inline-flex items-center justify-center gap-2 text-sm shadow-sm disabled:opacity-50 disabled:cursor-not-allowed cursor-pointer",
      "secondary" =>
        "mc-surface-2 mc-text border mc-border hover:border-[var(--mc-border-strong)] font-medium px-4 py-2.5 rounded-xl inline-flex items-center justify-center gap-2 text-sm transition cursor-pointer",
      "ghost" =>
        "mc-text-muted hover:mc-text hover:bg-[var(--mc-surface-2)] font-medium px-3 py-2 rounded-lg inline-flex items-center justify-center gap-2 text-sm transition cursor-pointer",
      "danger" =>
        "bg-red-700/85 hover:bg-red-600 text-white font-semibold px-4 py-2.5 rounded-xl inline-flex items-center justify-center gap-2 text-sm transition cursor-pointer"
    }

    assigns =
      assign(assigns, :computed_class, [Map.fetch!(variants, assigns.variant), assigns.class])

    if rest[:href] || rest[:navigate] || rest[:patch] do
      ~H"""
      <.link class={@computed_class} {@rest}>
        {render_slot(@inner_block)}
      </.link>
      """
    else
      ~H"""
      <button class={@computed_class} {@rest}>
        {render_slot(@inner_block)}
      </button>
      """
    end
  end

  @doc """
  Renders an input with label and error messages.
  """
  attr :id, :any, default: nil
  attr :name, :any
  attr :label, :string, default: nil
  attr :value, :any

  attr :type, :string,
    default: "text",
    values: ~w(checkbox color date datetime-local email file month number password
               search select tel text textarea time url week hidden)

  attr :field, Phoenix.HTML.FormField,
    doc: "a form field struct retrieved from the form, for example: @form[:email]"

  attr :errors, :list, default: []
  attr :checked, :boolean, doc: "the checked flag for checkbox inputs"
  attr :prompt, :string, default: nil, doc: "the prompt for select inputs"
  attr :options, :list, doc: "the options to pass to Phoenix.HTML.Form.options_for_select/2"
  attr :multiple, :boolean, default: false, doc: "the multiple flag for select inputs"
  attr :class, :any, default: nil, doc: "the input class to use over defaults"
  attr :error_class, :any, default: nil, doc: "the input error class to use over defaults"

  attr :rest, :global,
    include: ~w(accept autocomplete capture cols disabled form list max maxlength min minlength
                multiple pattern placeholder readonly required rows size step)

  def input(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    errors = if Phoenix.Component.used_input?(field), do: field.errors, else: []

    assigns
    |> assign(field: nil, id: assigns.id || field.id)
    |> assign(:errors, Enum.map(errors, &translate_error(&1)))
    |> assign_new(:name, fn -> if assigns.multiple, do: field.name <> "[]", else: field.name end)
    |> assign_new(:value, fn -> field.value end)
    |> input()
  end

  def input(%{type: "hidden"} = assigns) do
    ~H"""
    <input type="hidden" id={@id} name={@name} value={@value} {@rest} />
    """
  end

  def input(%{type: "checkbox"} = assigns) do
    assigns =
      assign_new(assigns, :checked, fn ->
        Phoenix.HTML.Form.normalize_value("checkbox", assigns[:value])
      end)

    ~H"""
    <div class="mb-3">
      <label for={@id} class="inline-flex items-center gap-2.5 text-sm mc-text cursor-pointer">
        <input
          type="hidden"
          name={@name}
          value="false"
          disabled={@rest[:disabled]}
          form={@rest[:form]}
        />
        <input
          type="checkbox"
          id={@id}
          name={@name}
          value="true"
          checked={@checked}
          class={@class || "size-4 rounded border mc-border accent-[#087A50]"}
          {@rest}
        />
        <span>{@label}</span>
      </label>
      <.error :for={msg <- @errors}>{msg}</.error>
    </div>
    """
  end

  def input(%{type: "select"} = assigns) do
    ~H"""
    <div class="mb-3">
      <label for={@id} class="block">
        <span
          :if={@label}
          class="block text-xs font-semibold uppercase tracking-wide mc-text-muted mb-1.5"
        >
          {@label}
        </span>
        <select
          id={@id}
          name={@name}
          class={[
            @class ||
              "w-full rounded-xl border mc-border mc-surface-2 px-3.5 py-2.5 text-sm mc-text focus:outline-none focus:border-[#087A50] focus:ring-1 focus:ring-[#087A50]",
            @errors != [] && (@error_class || "border-red-500/70")
          ]}
          multiple={@multiple}
          {@rest}
        >
          <option :if={@prompt} value="">{@prompt}</option>
          {Phoenix.HTML.Form.options_for_select(@options, @value)}
        </select>
      </label>
      <.error :for={msg <- @errors}>{msg}</.error>
    </div>
    """
  end

  def input(%{type: "textarea"} = assigns) do
    ~H"""
    <div class="mb-3">
      <label for={@id} class="block">
        <span
          :if={@label}
          class="block text-xs font-semibold uppercase tracking-wide mc-text-muted mb-1.5"
        >
          {@label}
        </span>
        <textarea
          id={@id}
          name={@name}
          class={[
            @class ||
              "w-full rounded-xl border mc-border mc-surface-2 px-3.5 py-2.5 text-sm mc-text placeholder:text-[var(--mc-text-muted)]/60 focus:outline-none focus:border-[#087A50] focus:ring-1 focus:ring-[#087A50]",
            @errors != [] && (@error_class || "border-red-500/70")
          ]}
          {@rest}
        >{Phoenix.HTML.Form.normalize_value("textarea", @value)}</textarea>
      </label>
      <.error :for={msg <- @errors}>{msg}</.error>
    </div>
    """
  end

  def input(assigns) do
    ~H"""
    <div class="mb-3">
      <label for={@id} class="block">
        <span
          :if={@label}
          class="block text-xs font-semibold uppercase tracking-wide mc-text-muted mb-1.5"
        >
          {@label}
        </span>
        <input
          type={@type}
          name={@name}
          id={@id}
          value={Phoenix.HTML.Form.normalize_value(@type, @value)}
          class={[
            @class ||
              "w-full rounded-xl border mc-border mc-surface-2 px-3.5 py-2.5 text-sm mc-text placeholder:text-[var(--mc-text-muted)]/60 focus:outline-none focus:border-[#087A50] focus:ring-1 focus:ring-[#087A50]",
            @errors != [] && (@error_class || "border-red-500/70")
          ]}
          {@rest}
        />
      </label>
      <.error :for={msg <- @errors}>{msg}</.error>
    </div>
    """
  end

  defp error(assigns) do
    ~H"""
    <p class="mt-1.5 flex gap-1.5 items-center text-xs text-red-400">
      <.icon name="hero-exclamation-circle" class="size-4 shrink-0" />
      <span>{render_slot(@inner_block)}</span>
    </p>
    """
  end

  @doc """
  Renders a header with title.
  """
  slot :inner_block, required: true
  slot :subtitle
  slot :actions

  def header(assigns) do
    ~H"""
    <header class={[@actions != [] && "flex items-center justify-between gap-6", "pb-4"]}>
      <div>
        <h1 class="text-xl font-bold tracking-tight mc-text">
          {render_slot(@inner_block)}
        </h1>
        <p :if={@subtitle != []} class="mt-1 text-sm mc-text-muted">
          {render_slot(@subtitle)}
        </p>
      </div>
      <div class="flex-none">{render_slot(@actions)}</div>
    </header>
    """
  end

  @doc """
  Renders a table with generic styling.
  """
  attr :id, :string, required: true
  attr :rows, :list, required: true
  attr :row_id, :any, default: nil
  attr :row_click, :any, default: nil
  attr :row_item, :any, default: &Function.identity/1

  slot :col, required: true do
    attr :label, :string
  end

  slot :action

  def table(assigns) do
    assigns =
      with %{rows: %Phoenix.LiveView.LiveStream{}} <- assigns do
        assign(assigns, row_id: assigns.row_id || fn {id, _item} -> id end)
      end

    ~H"""
    <div class="overflow-x-auto rounded-xl border mc-border mc-surface">
      <table class="w-full text-left text-sm">
        <thead class="mc-surface-2 border-b mc-border text-xs uppercase tracking-wider mc-text-muted">
          <tr>
            <th :for={col <- @col} class="px-4 py-3 font-semibold">{col[:label]}</th>
            <th :if={@action != []} class="px-4 py-3 text-right">
              <span class="sr-only">{gettext("Actions")}</span>
            </th>
          </tr>
        </thead>
        <tbody
          id={@id}
          phx-update={is_struct(@rows, Phoenix.LiveView.LiveStream) && "stream"}
          class="divide-y divide-[var(--mc-border)]"
        >
          <tr
            :for={row <- @rows}
            id={@row_id && @row_id.(row)}
            class="hover:bg-[var(--mc-surface-2)]/60"
          >
            <td
              :for={col <- @col}
              phx-click={@row_click && @row_click.(row)}
              class={["px-4 py-3 align-top", @row_click && "hover:cursor-pointer"]}
            >
              {render_slot(col, @row_item.(row))}
            </td>
            <td :if={@action != []} class="px-4 py-3 text-right whitespace-nowrap">
              <div class="inline-flex gap-2">
                <%= for action <- @action do %>
                  {render_slot(action, @row_item.(row))}
                <% end %>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  @doc """
  Renders a data list.
  """
  slot :item, required: true do
    attr :title, :string, required: true
  end

  def list(assigns) do
    ~H"""
    <ul class="divide-y divide-[var(--mc-border)] rounded-xl border mc-border mc-surface">
      <li :for={item <- @item} class="px-4 py-3">
        <div class="text-xs font-semibold uppercase tracking-wide mc-text-muted">{item.title}</div>
        <div class="mt-1 text-sm mc-text">{render_slot(item)}</div>
      </li>
    </ul>
    """
  end

  @doc """
  Renders a Heroicon.
  """
  attr :name, :string, required: true
  attr :class, :any, default: "size-4"

  def icon(%{name: "hero-" <> _} = assigns) do
    ~H"""
    <span class={[@name, @class]} />
    """
  end

  def show(js \\ %JS{}, selector) do
    JS.show(js,
      to: selector,
      time: 300,
      transition:
        {"transition-all ease-out duration-300",
         "opacity-0 translate-y-4 sm:translate-y-0 sm:scale-95",
         "opacity-100 translate-y-0 sm:scale-100"}
    )
  end

  def hide(js \\ %JS{}, selector) do
    JS.hide(js,
      to: selector,
      time: 200,
      transition:
        {"transition-all ease-in duration-200", "opacity-100 translate-y-0 sm:scale-100",
         "opacity-0 translate-y-4 sm:translate-y-0 sm:scale-95"}
    )
  end

  def translate_error({msg, opts}) do
    if count = opts[:count] do
      Gettext.dngettext(MuslimChatWeb.Gettext, "errors", msg, msg, count, opts)
    else
      Gettext.dgettext(MuslimChatWeb.Gettext, "errors", msg, opts)
    end
  end

  def translate_errors(errors, field) when is_list(errors) do
    for {^field, {msg, opts}} <- errors, do: translate_error({msg, opts})
  end
end
