defmodule KestrelWeb.AssignmentsLive.Index do
  @moduledoc """
  LiveView module for the /assignments page.
  """

  use KestrelWeb, :live_view

  alias Kestrel.Assignments
  alias KestrelWeb.PriorityContainer

  def mount(_params, _session, socket) do
    user = socket.assigns.current_user

    assignments = Assignments.list_assignments(user)
    now = DateTime.utc_now()
    user_time_zone = get_connect_params(socket)["time_zone"] || "UTC"

    assignments =
      Enum.map(assignments, fn a ->
        local_unlock = DateTime.shift_zone!(a.unlock_date, user_time_zone)
        local_due = DateTime.shift_zone!(a.due_date, user_time_zone)
        %{a | unlock_date: local_unlock, due_date: local_due}
      end)

    {available_by_priority, available_by_due_date} =
      Assignments.filter_assignments(:available, assignments, now)

    upcoming = Assignments.filter_assignments(:upcoming, assignments, now)
    completed = Assignments.filter_assignments(:completed, assignments, now)

    socket =
      socket
      |> assign(:available_by_priority, available_by_priority)
      |> assign(:available_by_due_date, available_by_due_date)
      |> assign(:upcoming, upcoming)
      |> assign(:completed, completed)
      |> assign(:connected, connected?(socket))
      |> assign(:user_time_zone, user_time_zone)

    {:ok, socket}
  end

  def render(assigns) do
    ~H"""
    <div id="assignment_list" class="flex flex-col justify-start max-w-[1300px]">
      <h2 class="text-trail-dust text-center m-1 mt-3.5 text-3xl">Available Now</h2>
      
      <div id="priority_available_list">
        <%= for {id, assignment_list} <- @available_by_priority do %>
          <.live_component
            id={id}
            module={PriorityContainer}
            assignment_list={assignment_list}
            connected={@connected}
            user_time_zone={@user_time_zone}
            group="priority_available"
          />
        <% end %>
      </div>
      
      <div id="due_date_available_list">
        <%= for {id, assignment_list} <- @available_by_due_date do %>
          <.live_component
            id={id}
            module={PriorityContainer}
            assignment_list={assignment_list}
            connected={@connected}
            user_time_zone={@user_time_zone}
            group="date_available"
          />
        <% end %>
      </div>
      
      <h2 class="text-trail-dust text-center m-4 text-3xl">Upcoming</h2>
      
      <div id="upcoming_list">
        <%= for {id, assignment_list} <- @upcoming do %>
          <.live_component
            id={id}
            module={PriorityContainer}
            assignment_list={assignment_list}
            connected={@connected}
            user_time_zone={@user_time_zone}
            group="upcoming"
          />
        <% end %>
      </div>
      
      <h2 class="text-trail-dust text-center m-4 text-3xl">Completed</h2>
      
      <div id="completed_list">
        <%= for {id, assignment_list} <- @completed do %>
          <.live_component
            id={id}
            module={PriorityContainer}
            assignment_list={assignment_list}
            connected={@connected}
            user_time_zone={@user_time_zone}
            group="completed"
          />
        <% end %>
      </div>
    </div>
    """
  end
end
