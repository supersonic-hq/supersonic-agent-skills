# From the board-management Supersonic checkout's apps/backend directory:
# mix test /absolute/path/to/supersonic-agent-skills/tests/board_guides_contract_test.exs
defmodule BoardGuidesContractTest do
  use Supersonic.DataCase, async: true

  alias Supersonic.Access
  alias SupersonicWeb.McpTools

  @guide Path.expand("../skills/supersonic/references/boards.md", __DIR__)

  test "execute the guide's Content example through one project grant; leave Engineering unchanged" do
    {:ok, project} = Access.create_project("Guides fixture")
    {:ok, member} = Access.add_member(project.id, :worker, "Fixture worker")
    {:ok, grant} = Access.issue(member)
    {:ok, actor} = Access.authenticate(grant.token)
    call = &McpTools.call(actor, &1, &2)
    pid = project.id

    {:ok, %{project_id: ^pid, boards: [%{id: engineering, name: "Default"}]}} =
      call.("list_boards", %{})

    {:ok, %{id: ^engineering}} =
      call.("rename_board", %{"board_id" => engineering, "name" => "Engineering"})

    {:ok, %{task_id: sentinel}} =
      call.("create", %{
        "board_id" => engineering,
        "title" => "Keep this task",
        "status" => "Ready",
        "role" => "developer"
      })

    {:ok, %{id: content}} = call.("create_board", %{"name" => "Content"})
    {:ok, %{project_id: ^pid, boards: active}} = call.("list_boards", %{})
    assert %{id: content, name: "Content"} in active
    assert {:error, {:board_selection_required, _}} = call.("list_tasks", %{})
    {:ok, engineering_before} = call.("list_tasks", %{"board_id" => engineering})
    assert [%{id: ^sentinel, leased: false}] = engineering_before.items
    {:ok, selected} = call.("open_board", %{"board_id" => content})

    base =
      Map.new([:roles, :statuses, :stage_order], &{Atom.to_string(&1), Map.fetch!(selected, &1)})

    [_, json] = Regex.run(~r/```json\n(.*?)\n```/s, File.read!(@guide))

    results =
      for [tool, args] <- Jason.decode!(json) do
        assert args["board_id"] == "$content"

        args =
          Map.new(args, fn
            {k, "$content"} -> {k, content}
            {k, "$base"} -> {k, base}
            entry -> entry
          end)

        assert {:ok, result} = call.(tool, args)
        result
      end

    assert [_, %{project: %{id: ^pid}, board: board, items: []}] = results
    assert board.id == content
    assert board.roles == ["editor", "reviewer"]
    assert board.stage_order == ["Pitch", "Editing", "Review", "Published"]
    assert board.statuses["Published"] == "completed"
    assert {:ok, ^engineering_before} = call.("list_tasks", %{"board_id" => engineering})
  end
end
