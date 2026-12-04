defmodule YasushisakaiCom.ProjectVisit do
  @moduledoc "HTML page views, aggregated by project and IP (not unique people)."
  use Ecto.Schema

  alias YasushisakaiCom.Repo

  schema "project_visits" do
    field :project, :string
    field :ip, :string
    field :count, :integer, default: 0
    field :last_visited_at, :utc_datetime
  end

  def increment(project, ip) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    Repo.insert(
      %__MODULE__{project: project, ip: ip, count: 1, last_visited_at: now},
      on_conflict: [inc: [count: 1], set: [last_visited_at: now]],
      conflict_target: [:project, :ip]
    )
  end
end
