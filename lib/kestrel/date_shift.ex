defmodule DateShift do
  @moduledoc """
  Allows for the shifting of DateTimes based on the current date.
  """

  @doc """
  Only intended to be used for test data creation. Shifts time by given number of days. A positive integer returns a future date, while a negative integer returns a past date. Time may be set via date_type to beginning of day by passing :unlock or end of day by passing :due.

  >Date.utc_today() => ~U[2026-01-15]

  >DateShift.shift_date(-5, :unlock) => ~U[2026-01-10 00:00:00]

  >DateShift.shift_date(5, :due) => ~U[2026-01-20 23:59:00]
  """
  @spec shift_date(integer(), atom()) :: %DateTime{}
  def shift_date(number_of_days_to_shift, date_type) do
    {:ok, unlock_datetime} =
      Date.utc_today()
      |> Date.shift(day: number_of_days_to_shift)
      |> make_time(date_type)

    unlock_datetime
  end

  defp make_time(date, :due), do: local_to_utc(date, ~T[23:59:00])
  defp make_time(date, :unlock), do: local_to_utc(date, ~T[00:00:00])
  defp make_time(date, :now), do: local_to_utc(date, ~T[19:34:56])
  defp make_time(date, :morning), do: local_to_utc(date, ~T[09:00:00])

  defp local_to_utc(date, time) do
    with {:ok, local} <- DateTime.new(date, time, "America/Chicago") do
      DateTime.shift_zone(local, "Etc/UTC")
    end
  end
end
