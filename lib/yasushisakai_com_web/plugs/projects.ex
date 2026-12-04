defmodule YasushisakaiComWeb.Plugs.Projects do
  @moduledoc """
  Serves standalone sites from priv/static/projects, with directory indexes.
  Only successful GETs for HTML count as views; assets and redirects do not.
  """
  @behaviour Plug
  import Plug.Conn
  require Logger

  def init(_opts) do
    Plug.Static.init(
      at: "/projects",
      from: {:yasushisakai_com, "priv/static/projects"},
      gzip: false,
      cache_control_for_etags: "public, max-age=0, must-revalidate"
    )
  end

  def call(%{path_info: ["projects", project | rest], method: method} = conn, opts)
      when method in ["GET", "HEAD"] do
    parts = [project | rest]

    # Validate before any filesystem lookup, including decoded path segments.
    if Enum.all?(parts, &safe_segment?/1) do
      serve(conn, opts, project, parts)
    else
      conn |> send_resp(404, "Not found") |> halt()
    end
  end

  def call(conn, _opts), do: conn

  defp safe_segment?(part) do
    part not in ["", ".", ".."] and not String.starts_with?(part, ".") and
      not String.contains?(part, ["/", "\\", <<0>>])
  end

  defp serve(conn, opts, project, parts) do
    root = Application.app_dir(:yasushisakai_com, "priv/static/projects")
    directory? = File.dir?(Path.join([root | parts]))

    if directory? and not String.ends_with?(conn.request_path, "/") do
      location = conn.request_path <> "/"
      location = if conn.query_string == "", do: location, else: location <> "?" <> conn.query_string

      conn
      |> put_resp_header("location", location)
      |> send_resp(301, "")
      |> halt()
    else
      path_info = if directory?, do: conn.path_info ++ ["index.html"], else: conn.path_info

      conn
      |> track_html(project, path_info)
      |> Map.put(:path_info, path_info)
      |> Plug.Static.call(opts)
      |> missing()
    end
  end

  defp missing(%{halted: true} = conn), do: conn
  defp missing(conn), do: conn |> send_resp(404, "Not found") |> halt()

  defp track_html(conn, project, path_info) do
    html? = String.downcase(Path.extname(List.last(path_info))) in [".html", ".htm"]

    if conn.method == "GET" and html? do
      ip = client_ip(conn)

      register_before_send(conn, fn conn ->
        if conn.status in [200, 304], do: record_visit(project, ip)
        conn
      end)
    else
      conn
    end
  end

  defp record_visit(project, ip) do
    case YasushisakaiCom.ProjectVisit.increment(project, ip) do
      {:ok, _} -> :ok
      {:error, _} -> Logger.warning("Could not record project visit")
    end
  rescue
    _ -> Logger.warning("Could not record project visit")
  end

  defp client_ip(conn) do
    # Trust this header only behind Fly's proxy, never arbitrary X-Forwarded-For.
    forwarded =
      if Application.get_env(:yasushisakai_com, :trust_fly_client_ip, false) do
        case get_req_header(conn, "fly-client-ip") do
          [ip] -> :inet.parse_address(String.to_charlist(ip))
          _ -> :error
        end
      end

    ip =
      case forwarded do
        {:ok, ip} -> ip
        _ -> conn.remote_ip
      end

    ip |> :inet.ntoa() |> to_string()
  end
end
