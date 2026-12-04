defmodule YasushisakaiComWeb.Plugs.ProjectsTest do
  use YasushisakaiComWeb.ConnCase, async: false

  alias YasushisakaiCom.{ProjectVisit, Repo}
  alias YasushisakaiComWeb.Plugs.Projects

  @base "/projects/learning_to_lean"

  setup do
    previous = Application.get_env(:yasushisakai_com, :trust_fly_client_ip)
    Application.put_env(:yasushisakai_com, :trust_fly_client_ip, false)

    on_exit(fn ->
      if is_nil(previous) do
        Application.delete_env(:yasushisakai_com, :trust_fly_client_ip)
      else
        Application.put_env(:yasushisakai_com, :trust_fly_client_ip, previous)
      end
    end)
  end

  test "endpoint redirects to a trailing slash, preserving query parameters", %{conn: conn} do
    conn = get(conn, @base <> "?lang=en")
    assert redirected_to(conn, 301) == @base <> "/?lang=en"
    assert Repo.all(ProjectVisit) == []
  end

  test "serves standalone HTML without the Phoenix layout and counts repeat views", %{conn: conn} do
    conn = get(conn, @base <> "/")
    assert html_response(conn, 200) =~ "Learning to Lean on Many Minds"
    refute conn.resp_body =~ "data-phx-main"

    get(build_conn(), @base <> "/index.html")
    assert [%{project: "learning_to_lean", ip: "127.0.0.1", count: 2}] = Repo.all(ProjectVisit)
  end

  test "serves JS, CSS, images and markdown without counting assets" do
    for {path, type} <- [
          {"script.js", "javascript"},
          {"style.css", "text/css"},
          {"assets/baseline.png", "image/png"}
        ] do
      conn = get(build_conn(), @base <> "/" <> path)
      assert conn.status == 200
      assert conn.halted
      assert [content_type] = get_resp_header(conn, "content-type")
      assert content_type =~ type
    end

    assert get(build_conn(), @base <> "/source.en.md").status == 200
    assert Repo.all(ProjectVisit) == []
  end

  test "HEAD and missing HTML do not count" do
    assert head(build_conn(), @base <> "/").status == 200
    assert get(build_conn(), @base <> "/missing.html").status == 404
    assert get(build_conn(), "/projects/no-such-project/").status == 404
    assert Repo.all(ProjectVisit) == []
  end

  test "HTML revalidation counts a view" do
    conn = get(build_conn(), @base <> "/")
    [etag] = get_resp_header(conn, "etag")

    conn =
      build_conn()
      |> put_req_header("if-none-match", etag)
      |> get(@base <> "/")

    assert conn.status == 304
    assert [%{count: 2}] = Repo.all(ProjectVisit)
  end

  test "different IPs have separate counters; untrusted headers are ignored" do
    build_conn()
    |> put_req_header("fly-client-ip", "203.0.113.1")
    |> put_req_header("x-forwarded-for", "203.0.113.2")
    |> get(@base <> "/")

    build_conn()
    |> Map.put(:remote_ip, {192, 0, 2, 10})
    |> get(@base <> "/")

    assert Enum.sort(Enum.map(Repo.all(ProjectVisit), & &1.ip)) == ["127.0.0.1", "192.0.2.10"]
  end

  test "Fly client IP is validated and normalized when explicitly trusted" do
    Application.put_env(:yasushisakai_com, :trust_fly_client_ip, true)

    for ip <- ["2001:db8::1", "not-an-ip"] do
      build_conn()
      |> put_req_header("fly-client-ip", ip)
      |> get(@base <> "/")
    end

    assert Enum.sort(Enum.map(Repo.all(ProjectVisit), & &1.ip)) == ["127.0.0.1", "2001:db8::1"]
  end

  test "rejects traversal and hidden path segments before accessing files" do
    for parts <- [
          ["projects", "learning_to_lean", "..", "index.html"],
          ["projects", "learning_to_lean", ".secret"],
          ["projects", "learning_to_lean", "../index.html"]
        ] do
      conn =
        Plug.Test.conn(:get, @base <> "/")
        |> Map.put(:path_info, parts)
        |> Projects.call(Projects.init([]))

      assert conn.status == 404
    end

    assert Repo.all(ProjectVisit) == []
  end

  test "does not intercept the rest of the website" do
    conn = Plug.Test.conn(:get, "/pages")
    assert Projects.call(conn, Projects.init([])) == conn
  end
end
