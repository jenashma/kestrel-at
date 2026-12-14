defmodule Kestrel.Assignments do
  @moduledoc """
  Context module for managing assignments and related data.
  """

  import Ecto.Query
  alias Kestrel.Repo
  alias Kestrel.Assignments.Assignment
  alias Kestrel.Assignments.Course
  alias Kestrel.Assignments.Status
  alias Kestrel.Assignments.Step
  alias Kestrel.Assignments.Type

  @doc """
  Returns all non-archived assignments for a given user. Assignments are ordered by priority, then due date, then name. Returns an empty list if the user has no non-archived assignments.

  ## Parameters

  - `user` - A `%Kestrel.Accounts.User{}` struct representing the authenticated user whose assignments need to be fetched.

  ## Returns

  A list of maps, each containing:
  - `:id` - UUID
  - `:name` - string
  - `:priority` - float
  - `:due_date` - UTC datetime
  - `:unlock_date` - UTC datetime
  - `:notes` - string or nil
  - `:course_code` - string
  - `:type_name` - string
  - `:status_name` - string
  - `:step_count` - integer
  - `:completed_step_count` - integer

  ## Examples

      iex> list_assignments(user)
      [%{name: "Assignment 1", ...}, ...]
  """
  @spec list_assignments(Kestrel.Accounts.User.t()) :: map()
  def list_assignments(user) do
    archived_status = Repo.get_by(Status, name: "Archived")

    Assignment
    |> join(:inner, [a], c in Course, on: a.course_id == c.id)
    |> join(:inner, [a, c], t in Type, on: a.type_id == t.id)
    |> join(:inner, [a, c, t], st in Status, on: a.status_id == st.id)
    |> join(:left, [a, c, t, st], s in Step, on: s.assignment_id == a.id)
    |> where([a], a.user_id == ^user.id)
    |> where([a], a.status_id != ^archived_status.id)
    |> group_by([a, c, t, st], [a.id, c.code, t.name, st.name])
    |> select([a, c, t, st, s], %{
      id: a.id,
      name: a.name,
      is_prioritized: a.is_prioritized,
      priority: a.priority,
      group_id: a.group_id,
      due_date: a.due_date,
      unlock_date: a.unlock_date,
      notes: a.notes,
      course_code: c.code,
      type_name: t.name,
      status_name: st.name,
      step_count: count(s.id),
      completed_step_count: count(s.completed_at)
    })
    |> Repo.all()
  end

  @doc """
  Splits the list of assignments into the Available Now, Upcoming, and Complete sections. Sorts by a priority field inside those segments, containerizes based on that priority split, and sorts inside the priority containers.

  ## Parameters

  - `atom` - an atom declaring the assignment grouping. Valid options are `:available`, `:upcoming`, and `completed`.
  - `assignments` - the list of assignment structs to filter.
  - `now` - the UTC datetime captured by the caller.

  ## Returns

  - filter_assignments(:available) => {list_by_priority_value, list_by_due_date}
  - filter_assignments(:upcoming) => list_by_unlock_date
  - filter_assignments(:completed) => list_by_due_date

  ## Examples

      iex> filter_assignments(:available, assignments, now)
      {[{available-by-priority-1, [%Assignment{}, ...]}, ...], [{available-by-due-date-2025-12-31, [%Assignment{}, ...]}, ...]}
  """
  def filter_assignments(:available, assignments, now) do
    {priority_raw, date_raw} =
      assignments
      |> Enum.filter(fn a ->
        DateTime.compare(a.unlock_date, now) != :gt and a.status_name != "Complete"
      end)
      |> Enum.split_with(fn a -> a.is_prioritized == true end)

    priority_list =
      priority_raw
      |> Enum.group_by(fn a -> trunc(a.priority) end)
      |> Enum.sort_by(fn {k, _v} -> k end)
      |> Enum.map(fn {priority, list} -> {priority, Enum.sort_by(list, & &1.priority)} end)
      |> Enum.map(fn {k, v} -> {"available-by-priority-#{k}", v} end)

    date_list =
      date_raw
      |> Enum.group_by(fn a -> DateTime.to_date(a.due_date) end)
      |> Enum.sort_by(fn {k, _v} -> k end, Date)
      |> Enum.map(fn {date, list} ->
        {date, Enum.sort_by(list, &{&1.course_code, &1.name})}
      end)
      |> Enum.map(fn {k, v} -> {"available-by-due-date-#{k}", v} end)

    {priority_list, date_list}
  end

  def filter_assignments(:upcoming, assignments, now) do
    assignments
    |> Enum.filter(fn a ->
      DateTime.compare(a.unlock_date, now) == :gt and a.status_name != "Complete"
    end)
    |> Enum.group_by(fn a -> DateTime.to_date(a.unlock_date) end)
    |> Enum.sort_by(fn {k, _v} -> k end, Date)
    |> Enum.map(fn {priority, list} ->
      {priority,
       Enum.sort_by(
         Enum.sort_by(list, &{&1.course_code, &1.name}),
         & &1.due_date,
         DateTime
       )}
    end)
    |> Enum.map(fn {k, v} -> {"upcoming-#{k}", v} end)
  end

  def filter_assignments(:completed, assignments, _now) do
    assignments
    |> Enum.filter(fn a -> a.status_name == "Complete" end)
    |> Enum.group_by(fn a -> DateTime.to_date(a.due_date) end)
    |> Enum.sort_by(fn {k, _v} -> k end, Date)
    |> Enum.map(fn {priority, list} ->
      {priority, Enum.sort_by(list, &{&1.course_code, &1.name})}
    end)
    |> Enum.map(fn {k, v} -> {"complete-#{k}", v} end)
  end
end
