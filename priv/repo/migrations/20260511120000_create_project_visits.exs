defmodule YasushisakaiCom.Repo.Migrations.CreateProjectVisits do
  use Ecto.Migration

  def change do
    create table(:project_visits) do
      add :project, :string, null: false
      add :ip, :string, null: false
      add :count, :bigint, null: false, default: 0
      add :last_visited_at, :utc_datetime, null: false
    end

    create unique_index(:project_visits, [:project, :ip])
  end
end
