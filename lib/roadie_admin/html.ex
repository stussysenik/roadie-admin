defmodule RoadieAdmin.HTML do
  @moduledoc false

  def dashboard(assigns) do
    body = """
    <main class="shell">
      <header class="masthead">
        <div>
          <p class="eyebrow">Remote Build Control Plane</p>
          <h1>Roadie Admin</h1>
          <p class="lede">Elixir, server-rendered HTML, durable run history, and no frontend build step. This is the stack I would still want to maintain in 2030.</p>
        </div>
        <dl class="facts">
          <div>
            <dt>Access</dt>
            <dd>#{escape(assigns.auth_mode)}</dd>
          </div>
          <div>
            <dt>Config</dt>
            <dd><code>#{escape(assigns.config_path)}</code></dd>
          </div>
          <div>
            <dt>Run Store</dt>
            <dd><code>#{escape(assigns.run_store_path)}</code></dd>
          </div>
        </dl>
      </header>

      <section class="overview">
        <article class="manifest">
          <h2>Stack Bet</h2>
          <p>Elixir plus Bandit beats NestJS here because the app is mostly orchestration, supervision, and HTML. You get fewer moving parts, safer concurrency, and a product surface that stays understandable.</p>
        </article>
        #{config_panel(assigns.config_result)}
      </section>

      <section class="workbench">
        <div class="section-heading">
          <p class="eyebrow">Command Deck</p>
          <h2>Preview first, execute second</h2>
        </div>
        <div class="workflow-grid">
          #{Enum.map_join(workflow_specs(), "", &workflow_card/1)}
        </div>
      </section>

      <section class="ledger">
        <div class="section-heading">
          <p class="eyebrow">Run Ledger</p>
          <h2>Recent sessions</h2>
        </div>
        #{runs_table(assigns.runs)}
      </section>
    </main>
    """

    layout("Roadie Admin", body, refresh?: assigns.active_runs?)
  end

  def run_detail(assigns) do
    run = assigns.run

    body = """
    <main class="shell shell-detail">
      <nav class="crumbs">
        <a href="/">Control Plane</a>
        <span>/</span>
        <span>Run ##{run.id}</span>
      </nav>

      <section class="detail-header">
        <div>
          <p class="eyebrow">Run Detail</p>
          <h1>#{escape(run.title)}</h1>
          <p class="lede">#{escape(run.summary || "Recorded workflow execution or preview.")}</p>
        </div>
        <div class="detail-facts">
          #{fact_block("Status", status_badge(run.status))}
          #{fact_block("Workflow", escape(Atom.to_string(run.workflow)))}
          #{fact_block("Mode", escape(Atom.to_string(run.mode)))}
          #{fact_block("Access", escape(assigns.auth_mode))}
        </div>
      </section>

      <section class="detail-grid">
        <aside class="detail-meta">
          <h2>Session Facts</h2>
          <dl class="meta-list">
            #{meta_row("Started", DateTime.to_iso8601(run.inserted_at))}
            #{meta_row("Finished", maybe_datetime(run.finished_at))}
            #{meta_row("Run ID", Integer.to_string(run.id))}
          </dl>
          <div class="detail-actions">
            <a class="button button-secondary" href="/">Back to dashboard</a>
          </div>
        </aside>
        <article class="terminal-panel">
          <div class="terminal-head">
            <h2>Console Transcript</h2>
            <p>Auto-refresh stays on while the run is queued or running.</p>
          </div>
          <pre>#{escape(run.output || "")}</pre>
        </article>
      </section>
    </main>
    """

    layout("Run ##{run.id}", body, refresh?: run.status in [:queued, :running])
  end

  def not_found do
    layout(
      "Not Found",
      """
      <main class="shell shell-detail">
        <nav class="crumbs">
          <a href="/">Control Plane</a>
          <span>/</span>
          <span>Not Found</span>
        </nav>
        <section class="detail-header">
          <div>
            <p class="eyebrow">Missing Resource</p>
            <h1>This run does not exist.</h1>
            <p class="lede">The ID is missing from the durable store or the history has been pruned.</p>
          </div>
        </section>
      </main>
      """
    )
  end

  defp layout(title, body, opts \\ []) do
    refresh_tag =
      if Keyword.get(opts, :refresh?, false) do
        ~s(<meta http-equiv="refresh" content="3">)
      else
        ""
      end

    """
    <!doctype html>
    <html lang="en">
      <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        #{refresh_tag}
        <title>#{escape(title)}</title>
        <style>
          :root {
            color-scheme: light;
            --bg: oklch(0.95 0.018 82);
            --paper: oklch(0.985 0.008 82);
            --panel: oklch(0.965 0.012 82);
            --ink: oklch(0.25 0.02 45);
            --muted: oklch(0.48 0.02 50);
            --line: oklch(0.82 0.02 72);
            --accent: oklch(0.56 0.11 38);
            --accent-soft: oklch(0.9 0.03 38);
            --success: oklch(0.56 0.11 145);
            --success-soft: oklch(0.92 0.03 145);
            --warning: oklch(0.64 0.12 80);
            --warning-soft: oklch(0.94 0.03 80);
            --danger: oklch(0.56 0.12 24);
            --danger-soft: oklch(0.93 0.03 24);
            --code-bg: oklch(0.19 0.015 285);
            --code-ink: oklch(0.94 0.015 85);
            --space-1: 0.25rem;
            --space-2: 0.5rem;
            --space-3: 0.75rem;
            --space-4: 1rem;
            --space-5: 1.5rem;
            --space-6: 2rem;
            --space-7: 3rem;
            --space-8: 4rem;
            --radius-sm: 0.75rem;
            --radius-md: 1.25rem;
            --radius-lg: 2rem;
          }

          * { box-sizing: border-box; }
          html { background: var(--bg); }
          body {
            margin: 0;
            min-height: 100vh;
            background:
              radial-gradient(circle at top left, oklch(1 0.01 85), transparent 32%),
              linear-gradient(180deg, oklch(0.97 0.012 85), var(--bg));
            color: var(--ink);
            font-family: Optima, Candara, "Segoe UI", sans-serif;
          }

          a { color: inherit; }
          code, pre { font-family: ui-monospace, "SFMono-Regular", Menlo, monospace; }
          .shell {
            width: min(1180px, calc(100vw - 2rem));
            margin: 0 auto;
            padding: var(--space-7) 0 var(--space-8);
          }

          .shell-detail { width: min(1240px, calc(100vw - 2rem)); }

          .eyebrow {
            margin: 0 0 var(--space-3);
            color: var(--muted);
            font-size: 0.74rem;
            letter-spacing: 0.18em;
            text-transform: uppercase;
          }

          h1, h2, h3, dt {
            font-family: "Iowan Old Style", "Palatino Linotype", "Book Antiqua", Palatino, Georgia, serif;
            font-weight: 600;
            letter-spacing: -0.02em;
          }

          h1 {
            margin: 0;
            font-size: clamp(2.9rem, 7vw, 5.3rem);
            line-height: 0.94;
            max-width: 9ch;
          }

          h2 {
            margin: 0;
            font-size: 2rem;
            line-height: 1;
          }

          h3 {
            margin: 0;
            font-size: 1.35rem;
            line-height: 1.05;
          }

          p, dd, li {
            margin: 0;
            color: var(--muted);
            font-size: 1rem;
            line-height: 1.55;
            max-width: 72ch;
          }

          .lede {
            margin-top: var(--space-4);
            font-size: 1.08rem;
            max-width: 62ch;
          }

          .masthead,
          .overview,
          .detail-header,
          .detail-grid {
            display: grid;
            gap: var(--space-5);
          }

          .masthead {
            grid-template-columns: minmax(0, 1.6fr) minmax(280px, 0.9fr);
            padding-bottom: var(--space-6);
            border-bottom: 1px solid var(--line);
          }

          .facts,
          .detail-facts {
            display: grid;
            gap: var(--space-4);
            align-content: start;
          }

          .facts div,
          .detail-facts div,
          .manifest,
          .config-panel,
          .workflow,
          .detail-meta,
          .terminal-panel {
            padding: var(--space-5);
            background: color-mix(in oklch, var(--paper) 82%, white);
            border: 1px solid var(--line);
            border-radius: var(--radius-md);
          }

          .facts dt,
          .detail-facts dt {
            font-size: 0.82rem;
            letter-spacing: 0.08em;
            text-transform: uppercase;
            color: var(--muted);
            font-family: Optima, Candara, "Segoe UI", sans-serif;
            margin-bottom: var(--space-2);
          }

          .facts dd,
          .detail-facts dd {
            color: var(--ink);
            font-size: 1rem;
            line-height: 1.35;
          }

          .overview {
            margin-top: var(--space-6);
            grid-template-columns: minmax(0, 1.1fr) minmax(320px, 0.95fr);
          }

          .workbench,
          .ledger {
            margin-top: var(--space-7);
          }

          .section-heading {
            display: grid;
            gap: var(--space-2);
            margin-bottom: var(--space-5);
          }

          .workflow-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(270px, 1fr));
            gap: var(--space-4);
          }

          .workflow {
            display: grid;
            gap: var(--space-4);
            align-content: start;
          }

          .workflow-head {
            display: flex;
            justify-content: space-between;
            align-items: start;
            gap: var(--space-3);
          }

          .workflow-key {
            color: var(--muted);
            font-size: 0.84rem;
            letter-spacing: 0.08em;
            text-transform: uppercase;
          }

          .workflow-form {
            display: grid;
            gap: var(--space-3);
          }

          .workflow-form label {
            display: grid;
            gap: var(--space-2);
            color: var(--muted);
            font-size: 0.88rem;
          }

          .workflow-actions {
            display: flex;
            flex-wrap: wrap;
            gap: var(--space-2);
          }

          .button,
          button,
          select {
            appearance: none;
            border: 1px solid color-mix(in oklch, var(--ink) 18%, var(--line));
            border-radius: 999px;
            padding: 0.78rem 1rem;
            background: var(--paper);
            color: var(--ink);
            font: inherit;
            text-decoration: none;
          }

          button.preview {
            background: color-mix(in oklch, var(--accent-soft) 65%, var(--paper));
          }

          button.execute {
            background: var(--ink);
            color: var(--paper);
          }

          .table-shell {
            overflow-x: auto;
            border: 1px solid var(--line);
            border-radius: var(--radius-md);
            background: color-mix(in oklch, var(--paper) 84%, white);
          }

          table {
            width: 100%;
            border-collapse: collapse;
            min-width: 760px;
          }

          th, td {
            text-align: left;
            padding: var(--space-4);
            border-bottom: 1px solid color-mix(in oklch, var(--line) 92%, white);
            vertical-align: top;
          }

          th {
            font-size: 0.8rem;
            letter-spacing: 0.08em;
            text-transform: uppercase;
            color: var(--muted);
            font-weight: 600;
          }

          td strong {
            display: block;
            margin-bottom: var(--space-1);
            color: var(--ink);
          }

          .run-link {
            text-decoration: none;
          }

          .run-link:hover strong {
            text-decoration: underline;
            text-decoration-thickness: 1px;
          }

          .badge {
            display: inline-flex;
            align-items: center;
            border-radius: 999px;
            padding: 0.36rem 0.7rem;
            font-size: 0.78rem;
            font-weight: 700;
            letter-spacing: 0.05em;
            text-transform: uppercase;
          }

          .badge-preview { background: var(--accent-soft); color: var(--accent); }
          .badge-queued, .badge-running { background: var(--warning-soft); color: var(--warning); }
          .badge-succeeded { background: var(--success-soft); color: var(--success); }
          .badge-failed { background: var(--danger-soft); color: var(--danger); }

          .crumbs {
            display: flex;
            gap: var(--space-2);
            align-items: center;
            margin-bottom: var(--space-5);
            color: var(--muted);
          }

          .crumbs a { text-decoration: none; }
          .crumbs a:hover { text-decoration: underline; }

          .detail-header {
            grid-template-columns: minmax(0, 1.45fr) minmax(260px, 0.75fr);
            padding-bottom: var(--space-5);
            border-bottom: 1px solid var(--line);
          }

          .detail-grid {
            margin-top: var(--space-6);
            grid-template-columns: minmax(250px, 0.62fr) minmax(0, 1.38fr);
          }

          .meta-list {
            display: grid;
            gap: var(--space-3);
            margin: var(--space-4) 0 0;
          }

          .meta-row {
            display: grid;
            gap: var(--space-1);
          }

          .meta-row dt {
            font-family: Optima, Candara, "Segoe UI", sans-serif;
            font-size: 0.82rem;
            letter-spacing: 0.08em;
            text-transform: uppercase;
            color: var(--muted);
          }

          .meta-row dd {
            color: var(--ink);
          }

          .detail-actions {
            margin-top: var(--space-5);
          }

          .terminal-panel {
            display: grid;
            gap: var(--space-4);
            align-content: start;
          }

          .terminal-head {
            display: grid;
            gap: var(--space-2);
          }

          pre {
            margin: 0;
            min-height: 420px;
            padding: var(--space-5);
            background: var(--code-bg);
            border-radius: var(--radius-sm);
            color: var(--code-ink);
            overflow-x: auto;
            white-space: pre-wrap;
            line-height: 1.55;
          }

          .empty {
            padding: var(--space-6);
            border: 1px solid var(--line);
            border-radius: var(--radius-md);
            background: color-mix(in oklch, var(--paper) 88%, white);
          }

          @media (max-width: 900px) {
            .masthead,
            .overview,
            .detail-header,
            .detail-grid {
              grid-template-columns: 1fr;
            }

            .shell {
              width: min(100vw - 1.25rem, 1180px);
              padding: var(--space-6) 0 var(--space-7);
            }
          }
        </style>
      </head>
      <body>
        #{body}
      </body>
    </html>
    """
  end

  defp config_panel({:ok, config}) do
    builder = get_in(config, ["builder", "sshTarget"]) || "missing"
    project_path = get_in(config, ["builder", "projectPath"]) || "missing"
    android = get_in(config, ["android", "deviceIP"])
    android_port = get_in(config, ["android", "adbPort"])
    installer = get_in(config, ["ios", "installer", "sshTarget"])

    """
    <article class="config-panel">
      <p class="eyebrow">Configured Reachability</p>
      <h2>Live environment snapshot</h2>
      <dl class="meta-list">
        #{meta_row("Builder", escape(builder))}
        #{meta_row("Project path", "<code>#{escape(project_path)}</code>")}
        #{meta_row("Android", if(android, do: "<code>#{escape("#{android}:#{android_port}")}</code>", else: "not configured"))}
        #{meta_row("iOS installer", installer || "not configured")}
      </dl>
    </article>
    """
  end

  defp config_panel({:error, reason}) do
    """
    <article class="config-panel">
      <p class="eyebrow">Configuration Fault</p>
      <h2>Roadie cannot load the active JSON file.</h2>
      <p>#{escape(reason)}</p>
    </article>
    """
  end

  defp workflow_specs do
    [
      %{
        key: "doctor",
        title: "Doctor",
        summary: RoadieAdmin.Planner.workflow_summary(:doctor),
        ios_mode?: false
      },
      %{
        key: "plan_all",
        title: "Plan All",
        summary: RoadieAdmin.Planner.workflow_summary(:plan_all),
        ios_mode?: false
      },
      %{
        key: "android_connect",
        title: "Android Connect",
        summary: RoadieAdmin.Planner.workflow_summary(:android_connect),
        ios_mode?: false
      },
      %{
        key: "android_logs",
        title: "Android Logs",
        summary: RoadieAdmin.Planner.workflow_summary(:android_logs),
        ios_mode?: false
      },
      %{
        key: "android_run",
        title: "Android Run",
        summary: RoadieAdmin.Planner.workflow_summary(:android_run),
        ios_mode?: false
      },
      %{
        key: "ios_build",
        title: "iOS Build",
        summary: RoadieAdmin.Planner.workflow_summary(:ios_build),
        ios_mode?: true
      },
      %{
        key: "ios_install",
        title: "iOS Install",
        summary: RoadieAdmin.Planner.workflow_summary(:ios_install),
        ios_mode?: true
      }
    ]
  end

  defp workflow_card(spec) do
    """
    <article class="workflow">
      <div class="workflow-head">
        <div>
          <p class="workflow-key">#{escape(spec.key)}</p>
          <h3>#{escape(spec.title)}</h3>
        </div>
        #{status_badge(:preview)}
      </div>
      <p>#{escape(spec.summary)}</p>
      <form class="workflow-form" method="post" action="/actions/#{escape(spec.key)}">
        #{maybe_mode_field(spec.ios_mode?)}
        <div class="workflow-actions">
          <button class="preview" name="mode" value="preview" type="submit">Preview</button>
          <button class="execute" name="mode" value="execute" type="submit">Execute</button>
        </div>
      </form>
    </article>
    """
  end

  defp maybe_mode_field(true) do
    """
    <label>
      Artifact
      <select name="ios_mode">
        <option value="app">Runner.app</option>
        <option value="ipa">Runner.ipa</option>
      </select>
    </label>
    """
  end

  defp maybe_mode_field(false), do: ""

  defp runs_table([]) do
    """
    <div class="empty">
      <p>No runs yet. Preview a workflow to capture the command plan, then execute when the transcript looks right.</p>
    </div>
    """
  end

  defp runs_table(runs) do
    rows =
      Enum.map_join(runs, "", fn run ->
        """
        <tr>
          <td>#{status_badge(run.status)}</td>
          <td>
            <a class="run-link" href="/runs/#{run.id}">
              <strong>#{escape(run.title)}</strong>
              <span>##{run.id}</span>
            </a>
          </td>
          <td>#{escape(run.summary || Atom.to_string(run.workflow))}</td>
          <td>#{escape(Atom.to_string(run.mode))}</td>
          <td><code>#{escape(DateTime.to_iso8601(run.inserted_at))}</code></td>
        </tr>
        """
      end)

    """
    <div class="table-shell">
      <table>
        <thead>
          <tr>
            <th>Status</th>
            <th>Run</th>
            <th>Purpose</th>
            <th>Mode</th>
            <th>Started</th>
          </tr>
        </thead>
        <tbody>
          #{rows}
        </tbody>
      </table>
    </div>
    """
  end

  defp fact_block(label, value) do
    """
    <div>
      <dt>#{escape(label)}</dt>
      <dd>#{value}</dd>
    </div>
    """
  end

  defp meta_row(label, value) do
    """
    <div class="meta-row">
      <dt>#{escape(label)}</dt>
      <dd>#{value}</dd>
    </div>
    """
  end

  defp maybe_datetime(nil), do: "still active"
  defp maybe_datetime(value), do: DateTime.to_iso8601(value)

  defp status_badge(status) do
    class =
      case status do
        :preview -> "badge badge-preview"
        :queued -> "badge badge-queued"
        :running -> "badge badge-running"
        :succeeded -> "badge badge-succeeded"
        :failed -> "badge badge-failed"
      end

    "<span class=\"#{class}\">#{escape(Atom.to_string(status))}</span>"
  end

  defp escape(value) do
    value
    |> to_string()
    |> Plug.HTML.html_escape()
    |> IO.iodata_to_binary()
  end
end
