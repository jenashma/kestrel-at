defmodule KestrelWeb.MinCard do
  use Phoenix.LiveComponent

  import Kestrel.Formatters

  @doc """
  Renders a card for each assignment that includes minimal detail for prioritization.

  ## Assigns

    - `:assignment` - A map containing assignment data as returned by `Assignments.list_assignments/1`.
    - `:user_time_zone` - The user's time zone string for date formatting.
    - :connected` - A boolean value indicating whether the LiveView WebSocket is connected.
  """
  def render(assigns) do
    ~H"""
    <div class="flex w-[300px] m-[3px_7px] p-[3px] border-2 rounded-[10px] bg-river-bed text-trail-dust font-inter justify-between">
      <div class="flex flex-col justify-start max-w-[180px] grow-2 m-[3px_auto] p-0.5 items-start">
        <p class="text-[10pt]">{@assignment.name}</p>
        
        <p class="text-[10pt]">
          {"Due: #{if @connected, do: format_date(@assignment.due_date, @user_time_zone), else: ""}"}
        </p>
        
        <div class="flex text-[8pt]">
          <p class="course_code">{@assignment.course_code}</p>
          
          <p class="ml-6 text-accent-mist">
            {"#{format_steps(@assignment.completed_step_count, @assignment.step_count)} #{if @assignment.step_count > 0, do: "steps complete", else: ""}"}
          </p>
        </div>
        
        <p class="truncate max-w-[inherit] text-[10pt]">{@assignment.notes}</p>
      </div>
      
      <div class="flex flex-col items-center text-center text-[0.65rem] font-bold">
        <p class="bg-accent-heather m-0.5 p-[0_5px] border-2 rounded-[10px] text-moss-brown">
          {@assignment.status_name}
        </p>
        
        <p class="bg-accent-mist m-0.5 p-[0_5px] border-2 rounded-[10px] text-moss-brown">
          {@assignment.type_name}
        </p>
      </div>
    </div>
    """
  end
end
