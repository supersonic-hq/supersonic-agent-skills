# From a board-aware Supersonic checkout's apps/backend directory:
# mix test /absolute/path/to/supersonic-agent-skills/tests/worker_board_contract_test.exs
defmodule WorkerBoardContractTest do
  use Supersonic.DataCase, async: true

  alias Supersonic.{Access, Boards, Repo}
  alias Supersonic.Boards.Board
  alias SupersonicWeb.McpTools

  test "two reviewer schedules survive a rename without crossing queues" do
    {:ok, project} = Access.create_project("Worker fixture")
    {:ok, member} = Access.add_member(project.id, :worker, "Fixture worker")
    {:ok, grant} = Access.issue(member)
    {:ok, actor} = Access.authenticate(grant.token)
    call = &McpTools.call(actor, &1, &2)
    first = Boards.default!(project.id)

    second =
      Repo.insert!(%Board{
        project_id: project.id,
        name: "Editorial",
        roles: first.roles,
        statuses: first.statuses,
        stage_order: first.stage_order
      })

    {:ok, %{project_id: pid, boards: choices}} = call.("list_boards", %{})
    assert pid == project.id
    assert Enum.sort(Enum.map(choices, & &1.id)) == Enum.sort([first.id, second.id])
    assert {:error, {:board_selection_required, _}} = call.("list_tasks", %{})

    # A fixture rename is not a new schedule or a change of grant.
    second |> Ecto.Changeset.change(name: "Publication") |> Repo.update!()
    {:ok, %{boards: renamed}} = call.("list_boards", %{})
    assert %{id: second.id, name: "Publication"} in renamed
    assert {:error, :not_found} = call.("list_tasks", %{"board_id" => Ecto.UUID.generate()})

    tasks =
      for board <- [first, second] do
        {:ok, %{task_id: id}} =
          call.("create", %{
            "board_id" => board.id,
            "role" => "reviewer",
            "title" => "Review",
            "status" => "Ready"
          })

        {board.id, id}
      end

    for {board_id, id} <- tasks do
      {:ok, %{project: %{id: ^pid}, board: %{id: ^board_id, roles: roles}}} =
        call.("list_tasks", %{"board_id" => board_id})

      assert "reviewer" in roles
      args = %{"board_id" => board_id, "role" => "reviewer", "run_id" => "fixture-" <> board_id}

      assert {:ok, %{outcome: "claimed", task: %{id: ^id, board_id: ^board_id}, lease_id: lease}} =
               call.("claim_next", args)

      assert {:ok, _} =
               call.(
                 "handoff",
                 Map.merge(args, %{
                   "task_id" => id,
                   "lease_id" => lease,
                   "checkpoint" => "Fixture verified",
                   "status" => "Done"
                 })
               )
    end
  end
end
